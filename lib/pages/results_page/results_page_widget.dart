import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/index.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:percent_indicator/percent_indicator.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'results_page_model.dart';
export 'results_page_model.dart';
import '/services/admob_service.dart';

class ResultsPageWidget extends StatefulWidget {
  const ResultsPageWidget({
    super.key,
    required this.finalScorePercentage,
    this.chapterID,
    this.userAnswers,
    this.accuracyPercentage,
    this.questions,
  });

  final double? finalScorePercentage;
  final String? chapterID;
  final dynamic userAnswers;
  final double? accuracyPercentage;
  final dynamic questions;

  static String routeName = 'ResultsPage';
  static String routePath = '/resultsPage';

  @override
  State<ResultsPageWidget> createState() => _ResultsPageWidgetState();
}

class _ResultsPageWidgetState extends State<ResultsPageWidget> {
  late ResultsPageModel _model;

  NativeAd? _nativeAd;
  bool _nativeLoaded = false;

  final scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => ResultsPageModel());

    // Native ad for results page (skips automatically for premium).
    AdMobService.instance.createNativeAd(onLoaded: () {
      if (!mounted) return;
      setState(() => _nativeLoaded = true);
    }).then((ad) {
      _nativeAd = ad;
    });
  }

  @override
  void dispose() {
    _nativeAd?.dispose();
    _model.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: Scaffold(
        key: scaffoldKey,
        backgroundColor: FlutterFlowTheme.of(context).primaryBackground,
        appBar: AppBar(
          backgroundColor: FlutterFlowTheme.of(context).primary,
          automaticallyImplyLeading: true,
          title: Text(
            'Results',
            style: FlutterFlowTheme.of(context).headlineMedium.override(
                  font: GoogleFonts.interTight(
                    fontWeight: FlutterFlowTheme.of(context).headlineMedium.fontWeight,
                    fontStyle: FlutterFlowTheme.of(context).headlineMedium.fontStyle,
                  ),
                  color: Colors.white,
                  fontSize: 22.0,
                  letterSpacing: 0.0,
                  fontWeight: FlutterFlowTheme.of(context).headlineMedium.fontWeight,
                  fontStyle: FlutterFlowTheme.of(context).headlineMedium.fontStyle,
                ),
          ),
          actions: [],
          centerTitle: false,
          elevation: 2.0,
        ),
        body: SafeArea(
          top: true,
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  FlutterFlowTheme.of(context).primary.withOpacity(0.10),
                  FlutterFlowTheme.of(context).primaryBackground,
                ],
              ),
            ),
            child: SingleChildScrollView(
              child: Column(
              mainAxisSize: MainAxisSize.max,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(height: 32.0),
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Text(
                    'Your Score',
                    style: FlutterFlowTheme.of(context).headlineMedium,
                  ),
                ),
                SizedBox(height: 32.0),
                CircularPercentIndicator(
                  percent: (widget.accuracyPercentage ?? widget.finalScorePercentage ?? 0.0) / 100,
                  radius: 80.0,
                  lineWidth: 12.0,
                  animation: true,
                  animateFromLastPercent: true,
                  progressColor: FlutterFlowTheme.of(context).primary,
                  backgroundColor: FlutterFlowTheme.of(context).accent3,
                  center: Text(
                    '${(widget.accuracyPercentage ?? widget.finalScorePercentage ?? 0.0).toStringAsFixed(1)}%',
                    style: FlutterFlowTheme.of(context).headlineMedium.override(
                          font: GoogleFonts.interTight(
                            fontWeight: FlutterFlowTheme.of(context).headlineMedium.fontWeight,
                            fontStyle: FlutterFlowTheme.of(context).headlineMedium.fontStyle,
                          ),
                          letterSpacing: 0.0,
                          fontWeight: FlutterFlowTheme.of(context).headlineMedium.fontWeight,
                          fontStyle: FlutterFlowTheme.of(context).headlineMedium.fontStyle,
                        ),
                  ),
                ).animate().fadeIn(duration: 450.ms).scale(begin: const Offset(0.95, 0.95)),
                SizedBox(height: 48.0),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: FlutterFlowTheme.of(context).secondaryBackground,
                      borderRadius: BorderRadius.circular(12.0),
                      border: Border.all(
                        color: (widget.accuracyPercentage ?? widget.finalScorePercentage ?? 0.0) >= 75
                            ? Colors.green
                            : (widget.accuracyPercentage ?? widget.finalScorePercentage ?? 0.0) >= 50
                                ? Colors.orange
                                : Colors.red,
                        width: 2.0,
                      ),
                    ),
                    padding: EdgeInsets.all(16.0),
                    child: Column(
                      children: [
                        Text(
                          () {
                            final score = widget.accuracyPercentage ?? widget.finalScorePercentage ?? 0.0;
                            if (score >= 75) {
                              return 'Outstanding! 🎉';
                            } else if (score >= 50) {
                              return 'Good! 👍';
                            } else {
                              return 'Keep Improving! 💪';
                            }
                          }(),
                          style: FlutterFlowTheme.of(context).headlineSmall.override(
                            font: GoogleFonts.inter(fontWeight: FontWeight.bold)),
                        ),
                        SizedBox(height: 8.0),
                        Text(
                          () {
                            final score = widget.accuracyPercentage ?? widget.finalScorePercentage ?? 0.0;
                            if (score >= 75) {
                              return 'Excellent performance! You have mastered this topic.';
                            } else if (score >= 50) {
                              return 'You did well! Keep practicing to improve further.';
                            } else {
                              return 'Practice more to master this topic.';
                            }
                          }(),
                          textAlign: TextAlign.center,
                          style: FlutterFlowTheme.of(context).bodyLarge,
                        ),
                      ],
                    ),
                  ).animate().fadeIn(duration: 500.ms).slideY(begin: 0.15, end: 0),
                ),
                SizedBox(height: 48.0),
                if (_nativeLoaded && _nativeAd != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: Container(
                      height: 120,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: AdWidget(ad: _nativeAd!),
                      ),
                    ),
                  ).animate().fadeIn(duration: 450.ms).slideY(begin: 0.10, end: 0),
                if (_nativeLoaded && _nativeAd != null) SizedBox(height: 16.0),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: ElevatedButton(
                    onPressed: () async {
                      // AdMob: rewarded before review (skip for premium).
                      await AdMobService.instance.showRewardedIfAllowed();
                      context.goNamed(
                        ReviewPageWidget.routeName,
                        queryParameters: {
                          'chapterID': serializeParam(widget.chapterID, ParamType.String),
                          'userAnswers': serializeParam(widget.userAnswers, ParamType.JSON),
                          'accuracyPercentage': serializeParam(widget.accuracyPercentage ?? widget.finalScorePercentage ?? 0.0, ParamType.double),
                          'questions': serializeParam(widget.questions, ParamType.JSON),
                        }.withoutNulls,
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: FlutterFlowTheme.of(context).primary,
                      padding: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 16.0),
                      minimumSize: Size(double.infinity, 50.0),
                    ),
                    child: Text(
                      'Review Answers',
                      style: FlutterFlowTheme.of(context).labelLarge.override(color: Colors.white),
                    ),
                  ).animate().fadeIn(duration: 550.ms).slideY(begin: 0.20, end: 0),
                ),
                SizedBox(height: 16.0),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: ElevatedButton(
                    onPressed: () {
                      context.goNamed('HomePage');
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: FlutterFlowTheme.of(context).secondary,
                      padding: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 16.0),
                      minimumSize: Size(double.infinity, 50.0),
                    ),
                    child: Text(
                      'Go to Home',
                      style: FlutterFlowTheme.of(context).labelLarge.override(color: Colors.white),
                    ),
                  ).animate().fadeIn(duration: 600.ms).slideY(begin: 0.22, end: 0),
                ),
              ],
            ),
            ),
          ),
        ),
      ),
    );
  }
}

