// supabase/functions/razorpay-webhook/index.ts
// Razorpay Webhook handler (recommended for production).
//
// Why:
// - Client-side signature verify is good UX, but webhooks are the source of truth.
// - Protects against network failures after payment.
//
// Setup (Supabase secrets):
// - PROJECT_URL (or SUPABASE_URL)
// - SERVICE_ROLE_KEY (or SUPABASE_SERVICE_ROLE_KEY)
// - RAZORPAY_WEBHOOK_SECRET
//
// In Razorpay Dashboard:
// - Settings -> Webhooks -> Add Webhook URL:
//   https://<project-ref>.supabase.co/functions/v1/razorpay-webhook
// - Events: payment.captured, order.paid
//
/// <reference types="jsr:@supabase/functions-js/edge-runtime.d.ts" />

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type, x-razorpay-signature",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function json(data: unknown, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

async function hmacSha256Hex(secret: string, data: Uint8Array): Promise<string> {
  const key = await crypto.subtle.importKey(
    "raw",
    new TextEncoder().encode(secret),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const sig = await crypto.subtle.sign("HMAC", key, data);
  return Array.from(new Uint8Array(sig))
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");
}

function timingSafeEqualHex(a: string, b: string): boolean {
  if (a.length !== b.length) return false;
  let out = 0;
  for (let i = 0; i < a.length; i++) out |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return out === 0;
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return json({ error: "Method not allowed" }, 405);

  const PROJECT_URL =
    Deno.env.get("PROJECT_URL") ?? Deno.env.get("SUPABASE_URL") ?? "";
  const SERVICE_ROLE_KEY =
    Deno.env.get("SERVICE_ROLE_KEY") ??
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ??
    "";
  const WEBHOOK_SECRET = Deno.env.get("RAZORPAY_WEBHOOK_SECRET") ?? "";

  if (!PROJECT_URL || !SERVICE_ROLE_KEY || !WEBHOOK_SECRET) {
    return json({ error: "Missing secrets" }, 500);
  }

  const sigHeader = (req.headers.get("x-razorpay-signature") ?? "").trim();
  if (!sigHeader) return json({ error: "Missing x-razorpay-signature" }, 400);

  const raw = new Uint8Array(await req.arrayBuffer());
  const computed = await hmacSha256Hex(WEBHOOK_SECRET, raw);
  if (!timingSafeEqualHex(computed, sigHeader)) {
    return json({ error: "Invalid signature" }, 400);
  }

  let payload: any = {};
  try {
    payload = JSON.parse(new TextDecoder().decode(raw));
  } catch (_) {
    return json({ error: "Invalid JSON" }, 400);
  }

  const supabaseAdmin = createClient(PROJECT_URL, SERVICE_ROLE_KEY, {
    auth: { persistSession: false },
  });

  // Best-effort: map webhook to purchase via order_id in notes.
  try {
    const event = payload?.event ?? "";
    const orderId =
      payload?.payload?.payment?.entity?.order_id ??
      payload?.payload?.order?.entity?.id ??
      null;

    if (orderId) {
      await supabaseAdmin
        .from("purchases")
        .update({ status: "paid", updated_at: new Date().toISOString() })
        .eq("razorpay_order_id", orderId);
    }

    return json({ ok: true, event, order_id: orderId });
  } catch (e) {
    return json({ ok: true, warning: "Webhook processed with warnings", details: String(e) });
  }
});
