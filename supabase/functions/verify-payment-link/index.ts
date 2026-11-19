// supabase/functions/verify-payment-link/index.ts
// Best-effort verification for Razorpay Payment Links.
//
// Why this exists:
// - Payment Links opened in an external browser often do not return a payment_id to the app.
// - Webhooks are the best long-term solution, but this endpoint provides a pragmatic
//   "verify on return" flow.
//
// What it does:
// - Requires a valid Supabase user JWT (Authorization: Bearer <access_token>).
// - Looks up the logged-in user's email (and phone if stored).
// - Queries Razorpay Payments API for recent payments.
// - Matches a captured payment by email/phone + expected amount for the plan.
// - If found, sets user_profiles.is_premium = true for that user.
//
// Secrets required (Supabase Project Settings -> Functions -> Secrets):
// - PROJECT_URL (or SUPABASE_URL)
// - SERVICE_ROLE_KEY (or SUPABASE_SERVICE_ROLE_KEY)
// - RAZORPAY_KEY_ID
// - RAZORPAY_KEY_SECRET
//
/// <reference types="jsr:@supabase/functions-js/edge-runtime.d.ts" />

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function json(data: unknown, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

// IMPORTANT: keep these in sync with Flutter payment link prices.
const PLAN_AMOUNT_PAISE: Record<string, number> = {
  // Rs 49
  unlock_1_exam_month: 4900,
  // Rs 79
  unlock_all_exams_month: 7900,
  // Rs 229
  unlock_all_exams_year: 22900,
};

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return json({ error: "Method not allowed" }, 405);

  const PROJECT_URL =
    Deno.env.get("PROJECT_URL") ?? Deno.env.get("SUPABASE_URL") ?? "";
  const SERVICE_ROLE_KEY =
    Deno.env.get("SERVICE_ROLE_KEY") ??
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ??
    "";
  const RZP_KEY_ID = Deno.env.get("RAZORPAY_KEY_ID") ?? "";
  const RZP_KEY_SECRET = Deno.env.get("RAZORPAY_KEY_SECRET") ?? "";

  if (!PROJECT_URL || !SERVICE_ROLE_KEY || !RZP_KEY_ID || !RZP_KEY_SECRET) {
    return json({ error: "Missing secrets" }, 500);
  }

  // Pull user JWT from Authorization header.
  const auth = (req.headers.get("Authorization") ?? "").trim();
  const jwt = auth.startsWith("Bearer ") ? auth.slice(7) : "";
  if (!jwt) return json({ error: "Missing Authorization Bearer token" }, 401);

  // Parse request.
  let body: any = {};
  try {
    body = await req.json();
  } catch (_) {
    return json({ error: "Invalid JSON" }, 400);
  }

  const plan = String(body?.plan ?? "").trim();
  const expectedAmount = PLAN_AMOUNT_PAISE[plan];
  if (!expectedAmount) {
    return json({
      error: "Invalid plan",
      allowed_plans: Object.keys(PLAN_AMOUNT_PAISE),
    }, 400);
  }

  const supabaseAdmin = createClient(PROJECT_URL, SERVICE_ROLE_KEY, {
    auth: { persistSession: false },
  });

  // Validate JWT and get user.
  const { data: userData, error: userErr } = await supabaseAdmin.auth.getUser(jwt);
  if (userErr || !userData?.user) {
    return json({
      error: "Invalid user token",
      details: userErr?.message ?? "unknown",
    }, 401);
  }

  const userId = userData.user.id;
  const userEmail = (userData.user.email ?? "").toLowerCase();

  // Fetch phone from profile (optional).
  let phone: string | null = null;
  try {
    const profile = await supabaseAdmin
      .from("user_profiles")
      .select("phone")
      .eq("id", userId)
      .maybeSingle();
    phone = (profile.data as any)?.phone ?? null;
  } catch (_) {
    phone = null;
  }

  // Query Razorpay recent payments.
  const basic = btoa(`${RZP_KEY_ID}:${RZP_KEY_SECRET}`);
  const rzUrl = `https://api.razorpay.com/v1/payments?count=50`;
  const rzResp = await fetch(rzUrl, {
    method: "GET",
    headers: {
      "Authorization": `Basic ${basic}`,
      "Content-Type": "application/json",
    },
  });

  if (!rzResp.ok) {
    const txt = await rzResp.text().catch(() => "");
    return json({ error: "Razorpay API error", status: rzResp.status, details: txt }, 502);
  }

  const rzJson: any = await rzResp.json();
  const items: any[] = Array.isArray(rzJson?.items) ? rzJson.items : [];

  // Match a payment:
  // - captured
  // - amount matches plan
  // - email matches (or contact matches phone)
  // - created within last 6 hours
  const nowSec = Math.floor(Date.now() / 1000);
  const maxAgeSec = 6 * 60 * 60;

  const matches = items.filter((p) => {
    if (!p) return false;
    if (p.status !== "captured") return false;
    if (Number(p.amount) !== expectedAmount) return false;
    const created = Number(p.created_at ?? 0);
    if (!created || (nowSec - created) > maxAgeSec) return false;

    const pEmail = String(p.email ?? "").toLowerCase();
    const pContact = String(p.contact ?? "");

    const emailOk = userEmail && pEmail && pEmail === userEmail;
    const phoneOk = phone && pContact && pContact.endsWith(String(phone));
    return emailOk || phoneOk;
  });

  const payment = matches.sort((a, b) => Number(b.created_at ?? 0) - Number(a.created_at ?? 0))[0];
  if (!payment) {
    return json({ ok: false, reason: "no_matching_payment_found" }, 200);
  }

  // Activate premium.
  try {
    await supabaseAdmin
      .from("user_profiles")
      .update({
        is_premium: true,
        updated_at: new Date().toISOString(),
      })
      .eq("id", userId);
  } catch (_) {
    // Continue.
  }

  return json({
    ok: true,
    payment_id: payment.id,
    amount: payment.amount,
    status: payment.status,
  });
});
