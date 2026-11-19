// supabase/functions/razorpay-verify/index.ts
// Verify Razorpay signature + grant entitlement
/// <reference types="jsr:@supabase/functions-js/edge-runtime.d.ts" />

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type, x-user-jwt",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function json(data: unknown, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

type VerifyBody = {
  razorpay_order_id?: string;
  razorpay_payment_id?: string;
  razorpay_signature?: string;
  plan?: string;
  exam_id?: string | null;
  purchase_id?: string | null;
};

function timingSafeEqualHex(a: string, b: string): boolean {
  // constant-time compare for same-length strings
  if (a.length !== b.length) return false;
  let out = 0;
  for (let i = 0; i < a.length; i++) out |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return out === 0;
}

async function hmacSha256Hex(secret: string, data: string): Promise<string> {
  const enc = new TextEncoder();
  const key = await crypto.subtle.importKey(
    "raw",
    enc.encode(secret),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const sig = await crypto.subtle.sign("HMAC", key, enc.encode(data));
  return Array.from(new Uint8Array(sig))
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");
}

function addMonths(date: Date, months: number): Date {
  const d = new Date(date);
  d.setMonth(d.getMonth() + months);
  return d;
}

// Must match create-order and Flutter app
const PLAN_META: Record<string, { months: number; exams: number | null }> = {
  unlock_1_exam_month: { months: 1, exams: 1 },
  unlock_2_exams_month: { months: 1, exams: 2 },
  year_all: { months: 12, exams: null },
};

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return json({ error: "Method not allowed" }, 405);

  try {
    const PROJECT_URL =
      Deno.env.get("PROJECT_URL") ?? Deno.env.get("SUPABASE_URL") ?? "";
    const SERVICE_ROLE_KEY =
      Deno.env.get("SERVICE_ROLE_KEY") ??
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ??
      "";
    const RAZORPAY_KEY_SECRET = Deno.env.get("RAZORPAY_KEY_SECRET") ?? "";

    if (!PROJECT_URL || !SERVICE_ROLE_KEY || !RAZORPAY_KEY_SECRET) {
      return json(
        {
          error:
            "Missing required secrets. Set PROJECT_URL (or SUPABASE_URL), SERVICE_ROLE_KEY (or SUPABASE_SERVICE_ROLE_KEY), RAZORPAY_KEY_SECRET.",
        },
        500,
      );
    }

    const supabaseAdmin = createClient(PROJECT_URL, SERVICE_ROLE_KEY, {
      auth: { persistSession: false },
    });

    let body: VerifyBody = {};
    try {
      body = (await req.json()) as VerifyBody;
    } catch (_e) {
      return json({ error: "Invalid JSON body" }, 400);
    }

    const orderId = String(body.razorpay_order_id ?? "").trim();
    const paymentId = String(body.razorpay_payment_id ?? "").trim();
    const signature = String(body.razorpay_signature ?? "").trim();
    const plan = String(body.plan ?? "").trim();
    const examId = body.exam_id ?? null;
    const purchaseId = body.purchase_id ?? null;

    if (!orderId || !paymentId || !signature || !plan) {
      return json(
        {
          error: "Missing required fields",
          required: [
            "razorpay_order_id",
            "razorpay_payment_id",
            "razorpay_signature",
            "plan",
          ],
        },
        400,
      );
    }

    const userJwt =
      (req.headers.get("x-user-jwt") ?? "").trim() ||
      (() => {
        const auth = req.headers.get("Authorization") ?? "";
        return auth.startsWith("Bearer ") ? auth.slice(7) : "";
      })();
    if (!userJwt) return json({ error: "Missing x-user-jwt" }, 401);

    const { data: userData, error: userErr } = await supabaseAdmin.auth.getUser(userJwt);
    if (userErr || !userData?.user) {
      return json({ error: "Invalid user token", details: userErr?.message }, 401);
    }
    const userId = userData.user.id;

    // Signature verification
    const computed = await hmacSha256Hex(RAZORPAY_KEY_SECRET, `${orderId}|${paymentId}`);
    if (!timingSafeEqualHex(computed, signature)) {
      return json({ error: "Signature verification failed" }, 400);
    }

    // Update purchases (best-effort)
    try {
      const upd = {
        status: "paid",
        razorpay_payment_id: paymentId,
        razorpay_signature: signature,
        updated_at: new Date().toISOString(),
      };
      if (purchaseId) {
        await supabaseAdmin.from("purchases").update(upd).eq("id", purchaseId).eq("user_id", userId);
      } else {
        await supabaseAdmin
          .from("purchases")
          .update(upd)
          .eq("razorpay_order_id", orderId)
          .eq("user_id", userId);
      }
    } catch (_e) {
      // ignore
    }

    const meta = PLAN_META[plan];
    if (!meta) {
      // Still verified payment, but plan is unknown
      return json({ ok: true, verified: true, warning: "Unknown plan, entitlement not granted" });
    }

    // Grant entitlement:
    // - Ads-free premium only for ₹79/month and ₹229/year
    // - ₹49 plan unlocks one exam only (no ads-free globally)
    const now = new Date();
    const expiresAt = addMonths(now, meta.months);
    const remainingUnlocks = meta.exams === null ? 999999 : meta.exams;

    // Update user_profiles with ONLY known columns so this never fails.
    // If you add more columns later (premium_plan, premium_expires_at, etc.),
    // you can extend this safely.
    const isAdsFreePlan = plan === "unlock_2_exams_month" || plan === "year_all";
    try {
      await supabaseAdmin
        .from("user_profiles")
        .upsert(
          {
            id: userId,
            is_premium: isAdsFreePlan,
            last_login: now.toISOString(),
          },
          { onConflict: "id" },
        );
    } catch (_e) {
      // ignore
    }

    // Optional: log into razorpay_payments table if it exists
    try {
      await supabaseAdmin.from("razorpay_payments").insert({
        user_id: userId,
        plan,
        exam_id: examId,
        razorpay_order_id: orderId,
        razorpay_payment_id: paymentId,
        razorpay_signature: signature,
        created_at: now.toISOString(),
      });
    } catch (_e) {
      // ignore
    }

    return json({
      ok: true,
      verified: true,
      user_id: userId,
      plan,
      exam_id: examId,
      premium_expires_at: expiresAt.toISOString(),
      remaining_exam_unlocks: remainingUnlocks,
    });
  } catch (e) {
    return json({ error: "Unexpected error", details: String(e) }, 500);
  }
});
