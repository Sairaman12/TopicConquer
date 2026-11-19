import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'premium_plans.dart';

/// Premium purchase using Razorpay **Payment Links**.
///
/// This avoids Edge Function JWT / order creation issues and works immediately.
///
/// Launch flow:
/// - Open the payment link in the browser.
/// - After payment, user returns to app and can tap "Refresh Premium".
///   (You can automate activation later using Razorpay webhooks.)
class RazorpayPaymentService {
  RazorpayPaymentService();

  // 🔗 Razorpay Payment Links (provided by you)
  static const String _link49 = 'https://rzp.io/rzp/sQX6G1Mw';
  static const String _link79 = 'https://rzp.io/rzp/k1PTJqJX';
  static const String _link229 = 'https://rzp.io/rzp/BzTIzYX';

  /// Open the correct payment link for the selected plan.
  ///
  /// Returns true if the link was opened successfully.
  static Future<bool> startPurchase({
    required BuildContext context,
    required String planId,
    String? examId,
  }) async {
    final plan = PremiumPlansLookup.byId(planId);
    if (plan == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invalid plan selected')),
      );
      return false;
    }

    // Require logged in user so we can attach user_id for tracking
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please login to purchase premium.')),
      );
      return false;
    }

    // Pick correct link
    final String baseUrl;
    if (plan.id == PremiumPlans.oneExam.id) {
      baseUrl = _link49;
    } else if (plan.id == PremiumPlans.twoExamsMonth.id) {
      baseUrl = _link79;
    } else {
      baseUrl = _link229;
    }

    // Add tracking params (does not affect Razorpay payment)
    final uri = Uri.parse(baseUrl).replace(
      queryParameters: <String, String>{
        'user_id': user.id,
        'plan': plan.id,
        if (examId != null && examId.isNotEmpty) 'exam_id': examId,
      },
    );

    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened) {
      // ignore: use_build_context_synchronously
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to open payment link.')),
      );
      return false;
    }

    // Mark as pending so we can auto-verify when the user returns to the app.
    // Payment links don't reliably return a payment_id to the app; verification
    // is done server-side by matching the latest captured payment for the
    // logged-in user's email and this plan amount.
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('pending_purchase', true);
      await prefs.setString('pending_plan', plan.id);
      await prefs.setString('pending_exam_id', examId ?? '');
      await prefs.setInt(
        'pending_started_ms',
        DateTime.now().millisecondsSinceEpoch,
      );
    } catch (_) {
      // Ignore.
    }

    // ignore: use_build_context_synchronously
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Payment page opened. Complete payment, then return to the app to activate your Premium plan.'),
        duration: Duration(seconds: 5),
      ),
    );
    return true;
  }
}
