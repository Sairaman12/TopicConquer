import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '/backend/supabase/supabase.dart';
import '/utils_app_error_helper.dart';

class LoginAuthWidget extends StatefulWidget {
  const LoginAuthWidget({super.key});

  static String routeName = 'LoginAuth';
  static String routePath = '/loginauth';

  @override
  State<LoginAuthWidget> createState() => _LoginAuthWidgetState();
}

class _LoginAuthWidgetState extends State<LoginAuthWidget>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final TabController _tabController;

  final _otpController = TextEditingController();
  bool _isLoading = false;

  final _signInEmailController = TextEditingController();
  final _signUpNameController = TextEditingController();
  final _signUpPhoneController = TextEditingController();
  final _signUpReferralCodeController = TextEditingController();
  final _signUpEmailController = TextEditingController();

  bool _signInOtpSent = false;
  bool _signUpOtpSent = false;

  static const _kPendingEmail = 'tc_pending_email';
  static const _kPendingIsSignUp = 'tc_pending_is_signup';
  static const _kPendingOtpSent = 'tc_pending_otp_sent';
  static const _kPendingTab = 'tc_pending_tab';
  static const _kLastLoggedInEmail = 'tc_last_logged_in_email';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tabController = TabController(length: 2, vsync: this);
    _restorePendingAuth();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tabController.dispose();
    _otpController.dispose();
    _signInEmailController.dispose();
    _signUpNameController.dispose();
    _signUpPhoneController.dispose();
    _signUpReferralCodeController.dispose();
    _signUpEmailController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      final email = _tabController.index == 0
          ? _signInEmailController.text.trim()
          : _signUpEmailController.text.trim();
      final isSignUp = _tabController.index == 1;
      final otpSent = isSignUp ? _signUpOtpSent : _signInOtpSent;
      if (email.isNotEmpty) {
        _persistPendingAuth(email: email, isSignUp: isSignUp, otpSent: otpSent);
      }
    }
  }

  void _showSnack(String msg, {bool ok = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: ok ? const Color(0xFF15803D) : const Color(0xFFDC2626),
      ),
    );
  }

  Future<void> _restorePendingAuth() async {
    final prefs = await SharedPreferences.getInstance();
    final email = prefs.getString(_kPendingEmail) ?? prefs.getString(_kLastLoggedInEmail);
    final isSignUp = prefs.getBool(_kPendingIsSignUp) ?? false;
    final otpSent = prefs.getBool(_kPendingOtpSent) ?? false;
    final tab = prefs.getInt(_kPendingTab);

    if (!mounted) return;

    if (email != null && email.isNotEmpty) {
      if (isSignUp) {
        _signUpEmailController.text = email;
      } else {
        _signInEmailController.text = email;
      }
    }

    setState(() {
      _signUpOtpSent = isSignUp ? otpSent : false;
      _signInOtpSent = !isSignUp ? otpSent : false;
    });

    if (tab != null && tab >= 0 && tab < 2) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _tabController.animateTo(tab);
      });
    }
  }

  Future<void> _persistPendingAuth({
    required String email,
    required bool isSignUp,
    required bool otpSent,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kPendingEmail, email);
    await prefs.setBool(_kPendingIsSignUp, isSignUp);
    await prefs.setBool(_kPendingOtpSent, otpSent);
    await prefs.setInt(_kPendingTab, isSignUp ? 1 : 0);
  }

  Future<void> _clearPendingAuth() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kPendingEmail);
    await prefs.remove(_kPendingIsSignUp);
    await prefs.remove(_kPendingOtpSent);
    await prefs.remove(_kPendingTab);
  }

  Future<void> _sendOtp(String email, {required bool forSignUp}) async {
    if (email.trim().isEmpty) {
      _showSnack('Please enter your email.');
      return;
    }

    if (forSignUp) {
      final name = _signUpNameController.text.trim();
      final phone = _signUpPhoneController.text.trim();
      if (name.isEmpty) {
        _showSnack('Please enter your full name.');
        return;
      }
      if (phone.isEmpty) {
        _showSnack('Please enter your phone number.');
        return;
      }
    }

    setState(() => _isLoading = true);
    try {
      await SupaFlow.client.auth
          .signInWithOtp(
            email: email.trim(),
            shouldCreateUser: forSignUp,
            emailRedirectTo: 'topicconquer://topicconquer.com',
          )
          .timeout(const Duration(seconds: 15));

      setState(() {
        if (forSignUp) {
          _signUpOtpSent = true;
        } else {
          _signInOtpSent = true;
        }
      });

      await _persistPendingAuth(email: email.trim(), isSignUp: forSignUp, otpSent: true);
      _showSnack('OTP sent successfully.', ok: true);
    } on TimeoutException catch (e) {
      _showSnack(userFacingErrorMessage(e));
    } catch (e) {
      _showSnack(userFacingErrorMessage(e, fallback: 'Unable to send OTP right now. Please try again.'));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _verifyOtpAndSignIn({required bool fromSignUp}) async {
    final email = (fromSignUp ? _signUpEmailController.text : _signInEmailController.text).trim();
    final token = _otpController.text.trim();

    if (email.isEmpty) {
      _showSnack('Email missing.');
      return;
    }
    if (token.isEmpty) {
      _showSnack('Please enter the OTP.');
      return;
    }

    setState(() => _isLoading = true);
    try {
      final res = await SupaFlow.client.auth.verifyOTP(
        type: OtpType.email,
        email: email,
        token: token,
      );

      final user = res.user;
      if (user == null) {
        throw Exception('OTP verification failed');
      }

      if (fromSignUp) {
        final uid = user.id;
        final existing = await UserProfilesTable().querySingleRow(
          queryFn: (q) => q.eq('id', uid),
        );

        if (existing.isEmpty) {
          final referral = _signUpReferralCodeController.text.trim();
          final userReferralCode = referral.isNotEmpty ? referral : _generateReferralCode();
          await UserProfilesTable().insert({
            'id': uid,
            'full_name': _signUpNameController.text.trim().isEmpty ? null : _signUpNameController.text.trim(),
            'phone_number': _signUpPhoneController.text.trim(),
            'referral_code': userReferralCode,
            'is_premium': false,
          });
        }
      }

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kLastLoggedInEmail, email);
      _otpController.clear();
      await _clearPendingAuth();

      if (mounted) {
        _showSnack('Signed in successfully!', ok: true);
        Future.delayed(const Duration(milliseconds: 250), () {
          if (mounted) context.go('/homePage');
        });
      }
    } catch (e) {
      _showSnack(userFacingErrorMessage(e, fallback: 'OTP verification failed. Please try again.'));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _generateReferralCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = Random();
    return String.fromCharCodes(
      Iterable<int>.generate(8, (_) => chars.codeUnitAt(random.nextInt(chars.length))),
    );
  }

  Widget _inputField({
    required TextEditingController controller,
    required String label,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(labelText: label),
    );
  }

  Widget _otpInput() {
    return TextField(
      controller: _otpController,
      keyboardType: TextInputType.number,
      decoration: const InputDecoration(
        labelText: 'OTP',
        hintText: 'Enter the 6-digit code',
      ),
    );
  }

  Widget _gradientHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF8F9CFF), Color(0xFF26C6F9)],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: const SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'TopicConquer',
              style: TextStyle(
                color: Colors.white,
                fontSize: 30,
                fontWeight: FontWeight.w800,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Prepare smarter with topic-wise practice, challenges, and premium plans.',
              style: TextStyle(color: Colors.white70, fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tabBar() {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 18, 20, 10),
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFD7DEE8)),
      ),
      child: TabBar(
        controller: _tabController,
        dividerColor: Colors.transparent,
        indicator: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [BoxShadow(color: Color(0x12000000), blurRadius: 8, offset: Offset(0, 3))],
        ),
        labelColor: const Color(0xFF111827),
        unselectedLabelColor: const Color(0xFF64748B),
        labelStyle: const TextStyle(fontWeight: FontWeight.w700),
        tabs: const [
          Tab(text: 'Sign In'),
          Tab(text: 'Sign Up'),
        ],
      ),
    );
  }

  Widget _card({required List<Widget> children}) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFDCE3EE), width: 1.2),
        boxShadow: const [BoxShadow(color: Color(0x10000000), blurRadius: 18, offset: Offset(0, 10))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7FAFF),
      body: Column(
        children: [
          _gradientHeader(),
          _tabBar(),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                ListView(
                  padding: const EdgeInsets.only(bottom: 24),
                  children: [
                    _card(children: [
                      const Text('Welcome back', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 6),
                      const Text('Sign in with your email OTP to continue.', style: TextStyle(color: Color(0xFF64748B))),
                      const SizedBox(height: 18),
                      _inputField(controller: _signInEmailController, label: 'Email', keyboardType: TextInputType.emailAddress),
                      const SizedBox(height: 14),
                      ElevatedButton(
                        onPressed: _isLoading ? null : () => _sendOtp(_signInEmailController.text, forSignUp: false),
                        child: _isLoading ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Send OTP'),
                      ),
                      if (_signInOtpSent) ...[
                        const SizedBox(height: 18),
                        _otpInput(),
                        const SizedBox(height: 14),
                        ElevatedButton(
                          onPressed: _isLoading ? null : () => _verifyOtpAndSignIn(fromSignUp: false),
                          child: _isLoading ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Verify & Sign In'),
                        ),
                      ],
                    ]),
                  ],
                ),
                ListView(
                  padding: const EdgeInsets.only(bottom: 24),
                  children: [
                    _card(children: [
                      const Text('Create your account', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 6),
                      const Text('Use email OTP to sign up and start practicing.', style: TextStyle(color: Color(0xFF64748B))),
                      const SizedBox(height: 18),
                      _inputField(controller: _signUpNameController, label: 'Full Name'),
                      const SizedBox(height: 12),
                      _inputField(controller: _signUpPhoneController, label: 'Phone Number', keyboardType: TextInputType.phone),
                      const SizedBox(height: 12),
                      _inputField(controller: _signUpReferralCodeController, label: 'Referral Code (optional)'),
                      const SizedBox(height: 12),
                      _inputField(controller: _signUpEmailController, label: 'Email', keyboardType: TextInputType.emailAddress),
                      const SizedBox(height: 14),
                      ElevatedButton(
                        onPressed: _isLoading ? null : () => _sendOtp(_signUpEmailController.text, forSignUp: true),
                        child: _isLoading ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Send OTP'),
                      ),
                      if (_signUpOtpSent) ...[
                        const SizedBox(height: 18),
                        _otpInput(),
                        const SizedBox(height: 14),
                        ElevatedButton(
                          onPressed: _isLoading ? null : () => _verifyOtpAndSignIn(fromSignUp: true),
                          child: _isLoading ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Verify & Create Account'),
                        ),
                      ],
                    ]),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
