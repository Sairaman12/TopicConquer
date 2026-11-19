// supabase/functions/razorpay-create-order/index.ts
// Robust Razorpay order creation (Supabase Edge Function)
// - Requires Supabase edge "Verify JWT with legacy secret" ON (caller must send anon key in Authorization)
// - Requires secrets set: PROJECT_URL (or SUPABASE_URL), SERVICE_ROLE_KEY (or SUPABASE_SERVICE_ROLE_KEY),
//   RAZORPAY_KEY_ID, RAZORPAY_KEY_SECRET
/// <reference types="jsr:@supabase/functions-js/edge-runtime.d.ts" />

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

// ---- CORS ----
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

type Body = {
  plan?: string;
  exam_id?: string | null;
};

// Pricing (in paise) — keep server-side so client can't tamper
const PLAN_MAP: Record<
  string,
  { amount: number; label: string; months: number; exams: number | null }
> = {
  // NOTE: IDs must match Flutter app (lib/services/premium_plans.dart)
  unlock_1_exam_month: {
    amount: 4900,
    label: "Unlock 1 Exam (1 month)",
    months: 1,
    exams: 1,
  },
  unlock_2_exams_month: {
    amount: 7900,
    label: "Unlock 2 Exams (1 month)",
    months: 1,
    exams: 2,
  },
  year_all: { amount: 22900, label: "All Exams (1 year)", months: 12, exams: null },
};

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return json({ error: "Method not allowed" }, 405);

  try {
    // Secrets (trim to avoid accidental whitespace/newlines)
    const PROJECT_URL =
      (Deno.env.get("PROJECT_URL") ?? Deno.env.get("SUPABASE_URL") ?? "").trim();
    const SERVICE_ROLE_KEY =
      (Deno.env.get("SERVICE_ROLE_KEY") ??
        Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ??
        "").trim();

    const RAZORPAY_KEY_ID = (Deno.env.get("RAZORPAY_KEY_ID") ?? "").trim();
    const RAZORPAY_KEY_SECRET = (Deno.env.get("RAZORPAY_KEY_SECRET") ?? "").trim();

    if (!PROJECT_URL || !SERVICE_ROLE_KEY || !RAZORPAY_KEY_ID || !RAZORPAY_KEY_SECRET) {
      return json(
        {
          error:
            "Missing required secrets. Set PROJECT_URL (or SUPABASE_URL), SERVICE_ROLE_KEY (or SUPABASE_SERVICE_ROLE_KEY), RAZORPAY_KEY_ID, RAZORPAY_KEY_SECRET.",
        },
        500,
      );
    }

    const supabaseAdmin = createClient(PROJECT_URL, SERVICE_ROLE_KEY, {
      auth: { persistSession: false },
    });

    let body: Body = {};
    try {
      body = (await req.json()) as Body;
    } catch (_e) {
      return json({ error: "Invalid JSON body" }, 400);
    }

    const plan = String(body.plan ?? "").trim();
    const exam_id = body.exam_id ?? null;
    const chosen = PLAN_MAP[plan];
    if (!chosen) {
      return json({ error: "Invalid plan", allowed_plans: Object.keys(PLAN_MAP) }, 400);
    }

    // Require user JWT (we pass it from Flutter as x-user-jwt)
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

    // Create a pending purchase row
    const receipt = `tm_${crypto.randomUUID().replaceAll("-", "").slice(0, 18)}`;
    const { data: purchaseRow, error: insErr } = await supabaseAdmin
      .from("purchases")
      .insert({
        user_id: userId,
        plan,
        exam_id,
        amount_paise: chosen.amount,
        currency: "INR",
        status: "created",
        razorpay_receipt: receipt,
      })
      .select("id")
      .single();

    if (insErr || !purchaseRow?.id) {
      return json({ error: "DB insert failed", details: insErr?.message }, 500);
    }

    // Create Razorpay order
    const basic = btoa(`${RAZORPAY_KEY_ID}:${RAZORPAY_KEY_SECRET}`);
    const rpResp = await fetch("https://api.razorpay.com/v1/orders", {
      method: "POST",
      headers: {
        Authorization: `Basic ${basic}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        amount: chosen.amount,
        currency: "INR",
        receipt,
        payment_capture: 1,
        notes: {
          purchase_id: purchaseRow.id,
          user_id: userId,
          plan,
          exam_id: exam_id ?? "",
        },
      }),
    });

    // Razorpay sometimes returns non-JSON on failures. Capture both.
    const rpText = await rpResp.text().catch(() => "");
    let rpJson: any = {};
    try {
      rpJson = rpText ? JSON.parse(rpText) : {};
    } catch {
      rpJson = { raw: rpText };
    }
    if (!rpResp.ok || !rpJson?.id) {
      await supabaseAdmin.from("purchases").update({ status: "failed" }).eq("id", purchaseRow.id);
      return json({ error: "Razorpay create order failed", status: rpResp.status, details: rpJson }, 502);
    }

    await supabaseAdmin
      .from("purchases")
      .update({ razorpay_order_id: rpJson.id, status: "order_created" })
      .eq("id", purchaseRow.id);

    return json({
      ok: true,
      key_id: RAZORPAY_KEY_ID,
      order_id: rpJson.id,
      amount: chosen.amount,
      currency: "INR",
      purchase_id: purchaseRow.id,
      plan,
      label: chosen.label,
    });
  } catch (e) {
    return json({ error: "Unexpected error", details: String(e) }, 500);
  }
});
