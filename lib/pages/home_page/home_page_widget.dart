import '/backend/supabase/supabase.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/index.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'home_page_model.dart';
export 'home_page_model.dart';

import '/services/premium_access_service.dart';
import '/utils_app_error_helper.dart';
import 'package:shared_preferences/shared_preferences.dart';

class HomePageWidget extends StatefulWidget {
  const HomePageWidget({super.key});

  static String routeName = 'HomePage';
  static String routePath = '/homePage';

  @override
  State<HomePageWidget> createState() => _HomePageWidgetState();
}

class _HomePageWidgetState extends State<HomePageWidget> {
  late HomePageModel _model;
  final scaffoldKey = GlobalKey<ScaffoldState>();
  static const _premiumReminderKey = 'premium_reminder_last_shown_ms';

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => HomePageModel());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _maybeShowPremiumReminder();
    });
  }

  Future<void> _maybeShowPremiumReminder() async {
    final prefs = await SharedPreferences.getInstance();
    final lastShownMs = prefs.getInt(_premiumReminderKey) ?? 0;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final isAdsFree = await PremiumAccessService.instance.isAdsFreeActive();
    if (isAdsFree) return;
    if (nowMs - lastShownMs < const Duration(hours: 5).inMilliseconds) return;
    if (!mounted) return;

    await prefs.setInt(_premiumReminderKey, nowMs);
    ScaffoldMessenger.of(context).showMaterialBanner(
      MaterialBanner(
        backgroundColor: const Color(0xFFEFF6FF),
        content: const Text(
          'Go ads free with our Premium plans. Unlock all exams for ₹49/month, ₹79/3 months, or ₹229/year.',
          style: TextStyle(color: Color(0xFF1F2937)),
        ),
        leading: const Icon(Icons.workspace_premium_rounded, color: Color(0xFF5B73F2)),
        actions: [
          TextButton(
            onPressed: () => ScaffoldMessenger.of(context).hideCurrentMaterialBanner(),
            child: const Text('Later'),
          ),
          TextButton(
            onPressed: () {
              ScaffoldMessenger.of(context).hideCurrentMaterialBanner();
              context.pushNamed(ProfilePageWidget.routeName);
            },
            child: const Text('View plans'),
          ),
        ],
      ),
    );
    Future.delayed(const Duration(seconds: 8), () {
      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentMaterialBanner();
      }
    });
  }

  @override
  void dispose() {
    _model.dispose();
    super.dispose();
  }

  Widget _topHeader(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF8F9CFF), Color(0xFF26C6F9)],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(24),
          bottomRight: Radius.circular(24),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Row(
          children: [
            Expanded(
              child: Text(
                'Home',
                style: FlutterFlowTheme.of(context).headlineMedium.override(
                      color: Colors.white,
                      fontSize: 30,
                      fontWeight: FontWeight.w700,
                      font: GoogleFonts.inter(fontWeight: FontWeight.w700),
                    ),
              ),
            ),
            _headerIcon(Icons.bar_chart_rounded, 'Topic Mastery', () {
              context.pushNamed(TopicMasteryPageWidget.routeName);
            }),
            const SizedBox(width: 8),
            _headerIcon(Icons.emoji_events_rounded, 'Competitions', () {
              context.pushNamed(CompetitionsPageWidget.routeName);
            }),
            const SizedBox(width: 8),
            _headerIcon(Icons.person_rounded, 'Profile', () {
              context.pushNamed(ProfilePageWidget.routeName);
            }),
          ],
        ),
      ),
    );
  }

  Widget _headerIcon(IconData icon, String tooltip, VoidCallback onTap) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.white.withOpacity(0.18),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Icon(icon, color: Colors.white, size: 24),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) async {
          if (didPop) return;
          await SystemNavigator.pop();
        },
        child: Scaffold(
        key: scaffoldKey,
        backgroundColor: FlutterFlowTheme.of(context).primaryBackground,
        body: Column(
          children: [
            _topHeader(context),
            Expanded(
              child: FutureBuilder<List<ExamsRow>>(
                future: ExamsTable().queryRows(queryFn: (q) => q.order('name')),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return const FriendlyErrorState(
                      title: 'Unable to load exams',
                    );
                  }
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final exams = snapshot.data!;
                  if (exams.isEmpty) {
                    return const FriendlyErrorState(
                      title: 'No exams available right now',
                    );
                  }
                  return GridView.builder(
                    padding: const EdgeInsets.all(16),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 14,
                      mainAxisSpacing: 14,
                      childAspectRatio: 0.86,
                    ),
                    itemCount: exams.length,
                    itemBuilder: (context, index) {
                      final exam = exams[index];
                      return InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () {
                          context.pushNamedAuth(
                            'ChapterSelectionPage',
                            context.mounted,
                            queryParameters: {
                              'examID': serializeParam(exam.id, ParamType.String),
                            }.withoutNulls,
                          );
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: const Color(0xFFD8E1F0), width: 1.2),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x0F000000),
                                blurRadius: 18,
                                offset: Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEFF4FF),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: const Color(0xFFD7E5FF)),
                                  ),
                                  child: const Icon(Icons.menu_book_rounded, color: Color(0xFF5B73F2)),
                                ),
                                const Spacer(),
                                Text(
                                  exam.name,
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: FlutterFlowTheme.of(context).titleMedium.override(
                                        font: GoogleFonts.inter(fontWeight: FontWeight.w700),
                                        color: const Color(0xFF111827),
                                        fontSize: 17,
                                      ),
                                ),
                                const SizedBox(height: 8),
                                const Row(
                                  children: [
                                    Text(
                                      'Open exam',
                                      style: TextStyle(
                                        color: Color(0xFF5B73F2),
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    SizedBox(width: 4),
                                    Icon(Icons.arrow_forward_rounded, color: Color(0xFF5B73F2), size: 18),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}
