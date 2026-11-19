import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../backend/supabase/supabase.dart';
import 'premium_plans.dart';
import 'razorpay_payment_service.dart';

/// Premium / entitlement helper.
///
/// Why this exists:
/// - `user_profiles.is_premium` is a simple flag but doesn't capture
///   premium expiries.
/// - We compute access based on the `purchases` table (source of truth).
///
/// Assumptions about `purchases` columns (created by your Edge Functions):
/// - user_id (uuid)
/// - status (text) = 'paid'
/// - plan (text)
/// - exam_id (uuid, nullable)
/// - created_at (timestamptz, default now())
class PremiumAccessService {
  PremiumAccessService._();

  static final PremiumAccessService instance = PremiumAccessService._();

  _PremiumAutoVerifyObserver? _observer;

  /// Enable auto-verification when returning from an external Razorpay payment link.
  /// Call once (recommended in main.dart after Supabase.initialize).
  void initAutoVerify() {
    _observer ??= _PremiumAutoVerifyObserver(this);
    WidgetsBinding.instance.addObserver(_observer!);
    // Also try once on app startup.
    unawaited(verifyPendingPurchase());
  }

  bool _promptShownThisRun = false;

  /// We keep track of the last exam context for optional upsell flows.
  String? pendingExamIdToUnlock;

  /// Whether we should show the "Go Premium" upsell once per app launch.
  bool get shouldShowUpsellThisRun => !_promptShownThisRun;

  void markUpsellShown() {
    _promptShownThisRun = true;
  }

  String? get _uid => Supabase.instance.client.auth.currentUser?.id;

  SupabaseClient get _supabase => Supabase.instance.client;

  Future<List<Map<String, dynamic>>> _paidPurchases() async {
    final uid = _uid;
    if (uid == null) return [];

    final now = DateTime.now();
    // 400 days window is enough for 1-year plan + buffer.
    final from = now.subtract(const Duration(days: 400)).toIso8601String();

    try {
      final res = await Supabase.instance.client
          .from('purchases')
          .select('plan, exam_id, status, created_at')
          .eq('user_id', uid)
          .eq('status', 'paid')
          .gte('created_at', from)
          .order('created_at', ascending: false);

      if (res is List) {
        return res.cast<Map<String, dynamic>>();
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  /// Ads-free premium for all paid plans.
  Future<bool> isAdsFreeActive() async {
    final purchases = await _paidPurchases();
    final now = DateTime.now();

    for (final p in purchases) {
      final plan = (p['plan'] ?? '').toString();
      final createdAt = DateTime.tryParse((p['created_at'] ?? '').toString());
      if (createdAt == null) continue;

      if (plan == PremiumPlans.allYear.id) {
        if (createdAt.add(const Duration(days: 365)).isAfter(now)) return true;
      }
      if (plan == PremiumPlans.twoExamsMonth.id) {
        if (createdAt.add(const Duration(days: 90)).isAfter(now)) return true;
      }
      if (plan == PremiumPlans.oneExam.id) {
        if (createdAt.add(const Duration(days: 30)).isAfter(now)) return true;
      }
    }
    return false;
  }

  /// Exam access:
  /// NOTE: Premium is OPTIONAL.
  /// Users can access all exams/tests even without premium.
  /// Premium only removes ads / gives extras.
  Future<bool> canAccessExam(String examId) async {
    return true;
  }

  /// Simple bottom sheet to upsell premium.
  ///
  /// If [examId] is provided, ₹49 plan will unlock that exam.
  Future<void> showPremiumBottomSheet(BuildContext context, {String? examId}) async {
    pendingExamIdToUnlock = examId;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) {
        return SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Go Premium',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                const Text('Go ads free with our Premium plans and unlock all exams.'),
                const SizedBox(height: 12),
                ...PremiumPlans.all.map((plan) {
                  final needsExam = false;
                  final disabled = false;
                  return Card(
                    child: ListTile(
                      title: Text(plan.title),
                      subtitle: Text(plan.subtitle),
                      trailing: const Icon(Icons.chevron_right),
                      enabled: !disabled,
                      onTap: disabled
                          ? null
                          : () async {
                              Navigator.of(context).pop();

                              // Must be logged in
                              if (Supabase.instance.client.auth.currentSession == null) {
                                // ignore: use_build_context_synchronously
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Please login to purchase premium.')),
                                );
                                return;
                              }

                              final opened = await RazorpayPaymentService.startPurchase(
                                context: context,
                                planId: plan.id,
                                examId: null,
                              );

                              if (opened) {
                                // ignore: use_build_context_synchronously
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Complete payment in browser, then come back and tap Refresh Premium.'),
                                  ),
                                );
                              }
                            },
                    ),
                  );
                }).toList(),
                const SizedBox(height: 8),
                Text(
                  'Tip: All Premium plans unlock all exams and remove ads. ₹49 for 1 month, ₹79 for 3 months, ₹229 for 1 year.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<String?> _pickExamId(BuildContext context) async {
    try {
      final exams = await ExamsTable().queryRows(
        queryFn: (q) => q.order('name', ascending: true),
      );

      if (exams.isEmpty) {
        // ignore: use_build_context_synchronously
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No exams found to unlock.')),
        );
        return null;
      }

      return await showDialog<String>(
        context: context,
        builder: (ctx) {
          return SimpleDialog(
            title: const Text('Select one exam'),
            children: [
              ...exams.take(50).map(
                (e) => SimpleDialogOption(
                  onPressed: () => Navigator.of(ctx).pop(e.id),
                  child: Text(e.name),
                ),
              ),
              if (exams.length > 50)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                  child: Text('Showing first 50 exams…', style: TextStyle(fontSize: 12)),
                ),
              SimpleDialogOption(
                onPressed: () => Navigator.of(ctx).pop(null),
                child: const Text('Cancel'),
              ),
            ],
          );
        },
      );
    } catch (e) {
      // ignore: use_build_context_synchronously
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to load exams right now. Please try again.')),
      );
      return null;
    }
  }

  Future<void> showExamPickerDialog(BuildContext context) async {
    final id = await _pickExamId(context);
    if (id != null) {
      pendingExamIdToUnlock = id;
    }
  }

  void setPendingExamToUnlock(String? examId) {
    pendingExamIdToUnlock = examId;
  }

  /// Refresh premium status after a successful purchase.
  ///
  /// We currently compute entitlements directly from the database on demand,
  /// so this is a safe no-op that keeps UI code simple.
  Future<void> refreshPremiumStatus() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return;
    try {
      // Touch the profile row so client-side caches/UI refresh.
      await _supabase
          .from('user_profiles')
          .select('is_premium')
          .eq('id', user.id)
          .maybeSingle();
    } catch (_) {
      // Ignore.
    }
  }

  /// If a payment link was opened, try to verify and activate premium.
  /// This is called automatically when the app resumes.
  Future<void> verifyPendingPurchase({BuildContext? context}) async {
    final prefs = await SharedPreferences.getInstance();
    final pending = prefs.getBool('pending_purchase') ?? false;
    if (!pending) return;

    final startedMs = prefs.getInt('pending_started_ms') ?? 0;
    final ageMs = DateTime.now().millisecondsSinceEpoch - startedMs;
    if (ageMs > const Duration(hours: 6).inMilliseconds) {
      await _clearPending(prefs);
      return;
    }

    final plan = prefs.getString('pending_plan') ?? '';
    final examIdRaw = prefs.getString('pending_exam_id') ?? '';
    final examId = examIdRaw.isEmpty ? null : examIdRaw;

    try {
      final res = await _supabase.functions.invoke(
        'verify-payment-link',
        body: {
          'plan': plan,
          'exam_id': examId,
        },
      );

      final data = res.data;
      final ok = (data is Map && data['ok'] == true);
      if (ok) {
        await _clearPending(prefs);
        if (context != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Premium activated ✅')),
          );
        }
      }
    } catch (_) {
      // Keep pending; user may not have completed payment yet.
    }
  }

  Future<void> _clearPending(SharedPreferences prefs) async {
    await prefs.remove('pending_purchase');
    await prefs.remove('pending_plan');
    await prefs.remove('pending_exam_id');
    await prefs.remove('pending_started_ms');
  }

  /// Public exam picker that returns the selected exam id (or null if cancelled).
  Future<String?> pickExamId(BuildContext context) async {
    return _pickExamId(context);
  }

}

class _PremiumAutoVerifyObserver with WidgetsBindingObserver {
  final PremiumAccessService _service;
  _PremiumAutoVerifyObserver(this._service);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _service.verifyPendingPurchase();
    }
  }
}
