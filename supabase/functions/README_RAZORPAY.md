# Razorpay (Secure) + Supabase Edge Functions

This project uses **Supabase Edge Functions** to keep your Razorpay `key_secret`
off the mobile app.

## Edge Functions

### 1) `razorpay-create-order`
Creates an order on Razorpay and returns `{ order_id }`.

### 2) `razorpay-verify`
Verifies payment signature and updates `public.user_profiles` (premium / unlocks)
and logs into `public.razorpay_payments`.

## Required Supabase Secrets (Dashboard → Project Settings → Edge Functions → Secrets)

- `RAZORPAY_KEY_ID` = your Razorpay Key ID
- `RAZORPAY_KEY_SECRET` = your Razorpay Key Secret
- `SUPABASE_URL` = your project URL
- `SUPABASE_SERVICE_ROLE_KEY` = service role key

## Deploy

Using Supabase CLI:

```bash
supabase functions deploy razorpay-create-order
supabase functions deploy razorpay-verify
```

## Notes

- The mobile app uses only `RAZORPAY_KEY_ID`.
- Signature verification happens in `razorpay-verify`.
- If you changed plan pricing, update both the app plans and verification rules.
