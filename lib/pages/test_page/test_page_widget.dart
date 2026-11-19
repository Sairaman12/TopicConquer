import '/auth/supabase_auth/auth_util.dart';
import '/backend/supabase/supabase.dart';
import '/flutter_flow/flutter_flow_icon_button.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import '/index.dart';
import 'package:flutter/material.dart';
import '/utils_app_error_helper.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:convert';
import 'package:flutter_animate/flutter_animate.dart';
import 'test_page_model.dart';
export 'test_page_model.dart';
import '/services/admob_service.dart';

class TestPageWidget extends StatefulWidget {
  const TestPageWidget({
    super.key,
    required this.subtopicUuid,
    // Default to 20 questions per test as per product requirement.
    this.questionLimit = 20,
  });

  final String subtopicUuid;
  final int questionLimit;

  static String routeName = 'TestPage';
  static String routePath = '/testPage';

  @override
  State<TestPageWidget> createState() => _TestPageWidgetState();
}

class _TestPageWidgetState extends State<TestPageWidget> {
  late TestPageModel _model;
  final scaffoldKey = GlobalKey<ScaffoldState>();
  late Future<List<QuestionsRow>> _questionsFuture;

  /// Parses the `options` column (dynamic) into a displayable list.
  /// Supports: List, Map (A/B/C/D keys), JSON string (list/map), and
  /// plain text (newline or "A) ..." style).
  List<String> _parseOptions(dynamic raw) {
    if (raw == null) return <String>[];

    // If already a list
    if (raw is List) {
      return raw
          .map((e) => e?.toString() ?? '')
          .where((s) => s.trim().isNotEmpty)
          .map((s) => s.trim())
          .toList();
    }

    // If map like {"A": "..", "B": ".."}
    if (raw is Map) {
      final map = raw.map((k, v) => MapEntry(k.toString(), v));
      const labels = ['A', 'B', 'C', 'D', 'E', 'F'];
      final out = <String>[];
      for (final l in labels) {
        final foundKey = map.keys
            .cast<String>()
            .firstWhere((k) => k.trim().toUpperCase() == l, orElse: () => '');
        if (foundKey.isNotEmpty) {
          final val = map[foundKey];
          final s = (val?.toString() ?? '').trim();
          if (s.isNotEmpty) out.add(s);
        }
      }
      // fallback: any remaining values
      if (out.isEmpty) {
        for (final v in map.values) {
          final s = (v?.toString() ?? '').trim();
          if (s.isNotEmpty) out.add(s);
        }
      }
      return out;
    }

    // If string: could be JSON list/map, or raw text.
    if (raw is String) {
      final s0 = raw.trim();
      if (s0.isEmpty) return <String>[];

      // Try JSON decode first.
      if (s0.startsWith('[') || s0.startsWith('{')) {
        try {
          final decoded = jsonDecode(s0);
          return _parseOptions(decoded);
        } catch (_) {
          // fall through
        }
      }

      // Handle "A) ... B) ..." in a single line by injecting newlines.
      var s = s0;
      for (final l in ['A', 'B', 'C', 'D', 'E', 'F']) {
        s = s.replaceAll(
          RegExp('${l}\\s*[\\)\\.:\\-]\\s*', caseSensitive: false),
          '\\n',
        );
      }

      // Split lines first.
      List<String> parts = s.split(RegExp(r'\\r?\\n'));
      parts = parts.map((p) => p.trim()).where((p) => p.isNotEmpty).toList();

      // If still single chunk, try common separators.
      if (parts.length <= 1) {
        final alt = s0.contains('||')
            ? s0.split('||')
            : (s0.contains('|') ? s0.split('|') : <String>[s0]);
        parts = alt.map((p) => p.trim()).where((p) => p.isNotEmpty).toList();
      }

      // Strip leading labels like "A", "B." etc per line.
      parts = parts
          .map((p) =>
              p.replaceFirst(RegExp(r'^[A-Fa-f]\\s*[\\)\\.:\\-]\\s*'), '').trim())
          .where((p) => p.isNotEmpty)
          .toList();

      return parts;
    }

    // Unknown type
    return <String>[];
  }

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => TestPageModel());
    _model.userAnswers ??= {};

    // IMPORTANT: Fetch questions ONLY ONCE per test attempt.
    // If we fetch inside build(), selecting an option triggers setState -> rebuild -> new query -> questions "change".
    _questionsFuture = _model.fetchUniqueQuestions(
      subtopicId: widget.subtopicUuid,
      limit: widget.questionLimit,
    );
  }

  @override
  void dispose() {
    _model.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<QuestionsRow>>(
      future: _questionsFuture,
      builder: (context, snapshot) {
        // Check for errors first
        if (snapshot.hasError) {
          return Scaffold(
            backgroundColor: FlutterFlowTheme.of(context).primaryBackground,
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Error loading questions',
                      style: FlutterFlowTheme.of(context).titleMedium,
                    ),
                    const SizedBox(height: 16.0),
                    Text(
                      userFacingErrorMessage(snapshot.error, fallback: 'Unable to load questions right now.'),
                      textAlign: TextAlign.center,
                      style: FlutterFlowTheme.of(context).bodySmall,
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        // Show loading while fetching data
        if (!snapshot.hasData) {
          return Scaffold(
            backgroundColor: FlutterFlowTheme.of(context).primaryBackground,
            body: Center(
              child: SizedBox(
                width: 50.0,
                height: 50.0,
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(
                    FlutterFlowTheme.of(context).primary,
                  ),
                ),
              ),
            ),
          );
        }

        // Hard-cap to the requested number of questions (20 by default).
        // This protects against any accidental route defaults or future backend changes.
        final questionsRows = (snapshot.data ?? <QuestionsRow>[])
            .take(widget.questionLimit)
            .toList();
        
        debugPrint('TEST PAGE DEBUG:');
        debugPrint('Subtopic UUID: ${widget.subtopicUuid}');
        debugPrint('Questions count: ${questionsRows.length}');
        debugPrint('Questions: $questionsRows');

        return GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(),
          child: Scaffold(
            key: scaffoldKey,
            backgroundColor: FlutterFlowTheme.of(context).primaryBackground,
            appBar: AppBar(
              backgroundColor: FlutterFlowTheme.of(context).primary,
              automaticallyImplyLeading: true,
              leading: FlutterFlowIconButton(
                borderColor: Colors.transparent,
                borderRadius: 30.0,
                borderWidth: 1.0,
                buttonSize: 60.0,
                icon: const Icon(
                  Icons.arrow_back_rounded,
                  color: Colors.white,
                  size: 30.0,
                ),
                onPressed: () async {
                  context.pop();
                },
              ),
              title: Text(
                'Quiz',
                style: FlutterFlowTheme.of(context).headlineMedium.override(
                      font: GoogleFonts.interTight(
                        fontWeight:
                            FlutterFlowTheme.of(context).headlineMedium.fontWeight,
                      ),
                      color: Colors.white,
                      fontSize: 22.0,
                      letterSpacing: 0.0,
                    ),
              ),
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
                      FlutterFlowTheme.of(context).primary.withOpacity(0.06),
                      FlutterFlowTheme.of(context).primaryBackground,
                    ],
                  ),
                ),
                child: questionsRows.isEmpty
                    ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'No questions available',
                            style: FlutterFlowTheme.of(context).bodyLarge,
                          ),
                          const SizedBox(height: 16.0),
                          Text(
                            'Subtopic UUID: ${widget.subtopicUuid}',
                            style: FlutterFlowTheme.of(context).bodySmall,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8.0),
                          Text(
                            'Questions fetched: ${questionsRows.length}',
                            style: FlutterFlowTheme.of(context).bodySmall,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    )
                    : SingleChildScrollView(
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          mainAxisSize: MainAxisSize.max,
                          children: [
                            ...List.generate(
                              questionsRows.length,
                              (questionIndex) {
                                final question = questionsRows[questionIndex];
                                
                                // Parse options safely (List / Map / JSON string / plain text)
                                final optionsList = _parseOptions(question.options);

                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 24.0),
                                  child: Material(
                                    color: Colors.transparent,
                                    elevation: 2.0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12.0),
                                    ),
                                    child: Container(
                                      width: double.infinity,
                                      decoration: BoxDecoration(
                                        color: FlutterFlowTheme.of(context)
                                            .secondaryBackground,
                                        borderRadius:
                                            BorderRadius.circular(12.0),
                                        border: Border.all(
                                          color: FlutterFlowTheme.of(context)
                                              .alternate,
                                          width: 1.0,
                                        ),
                                      ),
                                      child: Padding(
                                        padding: const EdgeInsets.all(16.0),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.max,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Q${questionIndex + 1}: ${question.content}',
                                              style: FlutterFlowTheme.of(context)
                                                  .titleMedium
                                                  .override(
                                                    font: GoogleFonts.inter(
                                                      fontWeight: FontWeight.w600,
                                                    ),
                                                    letterSpacing: 0.0,
                                                  ),
                                            ),
                                            const SizedBox(height: 16.0),
                                            ...List.generate(
                                              optionsList.length,
                                              (optionIndex) {
                                                final optionLabel = String
                                                    .fromCharCode(65 +
                                                        optionIndex); // A, B, C, D
                                                final selectedLabel = _model.userAnswers[question.id];
                                                final isAnswered = selectedLabel != null;
                                                final isSelected = selectedLabel == optionLabel;
                                                final correctLabel = question.correctOption;
                                                final isCorrectOption = (correctLabel == optionLabel);

                                                // Styling rules (TEST MODE):
                                                // - Always highlight ONLY the selected option.
                                                // - Do NOT reveal correct answer on the Test page.
                                                Color bgColor;
                                                Color borderColor;
                                                Color textColor;

                                                bgColor = isSelected
                                                    ? FlutterFlowTheme.of(context).primary
                                                    : FlutterFlowTheme.of(context).primaryBackground;
                                                borderColor = isSelected
                                                    ? FlutterFlowTheme.of(context).primary
                                                    : FlutterFlowTheme.of(context).alternate;
                                                textColor = isSelected ? Colors.white : Colors.black;

                                                return Padding(
                                                  padding: const EdgeInsets.only(
                                                      bottom: 12.0),
                                                  child: GestureDetector(
                                                    onTap: () {
                                                      setState(() {
                                                        _model.userAnswers[
                                                            question.id] =
                                                            optionLabel;
                                                      });
                                                    },
                                                    child: Container(
                                                      width: double.infinity,
                                                      decoration: BoxDecoration(
                                                        color: bgColor,
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(8.0),
                                                        border: Border.all(
                                                          color: borderColor,
                                                          width: 2.0,
                                                        ),
                                                      ),
                                                      child: Padding(
                                                        padding:
                                                            const EdgeInsets.all(
                                                                12.0),
                                                        child: Row(
                                                          children: [
                                                            Container(
                                                              width: 32.0,
                                                              height: 32.0,
                                                              decoration:
                                                                  BoxDecoration(
                                                                color: isSelected ? borderColor : Colors.transparent,
                                                                borderRadius:
                                                                    BorderRadius
                                                                        .circular(
                                                                            16.0),
                                                                border: Border
                                                                    .all(
                                                                  color: borderColor,
                                                                  width: 2.0,
                                                                ),
                                                              ),
                                                              child: Center(
                                                                child: Text(
                                                                  optionLabel,
                                                                  style: FlutterFlowTheme
                                                                          .of(context)
                                                                      .bodyMedium
                                                                      .override(
                                                                        font: GoogleFonts
                                                                            .inter(
                                                                          fontWeight:
                                                                              FontWeight
                                                                                  .bold,
                                                                        ),
                                                                        color: isSelected ? Colors.white : FlutterFlowTheme.of(context).primary,
                                                                        letterSpacing:
                                                                            0.0,
                                                                      ),
                                                                ),
                                                              ),
                                                            ),
                                                            const SizedBox(
                                                                width: 12.0),
                                                            Expanded(
                                                              child: Text(
                                                                optionsList[
                                                                    optionIndex],
                                                                style: FlutterFlowTheme
                                                                        .of(context)
                                                                    .bodyMedium
                                                                    .override(
                                                                      color: textColor,
                                                                      font: GoogleFonts
                                                                          .inter(
                                                                        fontWeight:
                                                                            FontWeight
                                                                                .w500,
                                                                      ),
                                                                      letterSpacing:
                                                                          0.0,
                                                                    ),
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                );
                                              },
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ).animate()
                                    .fadeIn(duration: 320.ms, delay: (25 * questionIndex).ms)
                                    .slideY(begin: 0.08, end: 0);
                              },
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 24.0),
                              child: FFButtonWidget(
                                onPressed: () async {
                                  // AdMob: show interstitial before results (skip for premium).
                                    // Never let ads block navigation. If an interstitial hangs,
                                    // we still proceed to Results.
                                    await AdMobService.instance
                                        .showInterstitialIfAllowed()
                                        .timeout(const Duration(seconds: 10),
                                            onTimeout: () {});
                                  final correctCount = questionsRows
                                      .where((q) =>
                                          _model.userAnswers[q.id] ==
                                          q.correctOption)
                                      .length;
                                  final accuracyPercentage =
                                      questionsRows.isEmpty
                                          ? 0.0
                                          : (correctCount /
                                                  questionsRows.length) *
                                              100.0;
                                  
                                  // Save score to database
                                  _model.finalScore =
                                      await TopicMasteryTable().insert({
                                    'user_id': currentUserUid,
                                    'subtopics_id': widget.subtopicUuid,
                                    'accuracy_percentage': accuracyPercentage,
                                  });

                                  // Save an aggregated test attempt for
                                  // eligibility + analytics (used by
                                  // Competitions page week/month counters).
                                  // NOTE: `test_results` table requires
                                  // (score, total_questions) as NOT NULL.
                                  try {
                                    await TestResultsTable().insert({
                                      'user_id': currentUserUid,
                                      'score': correctCount,
                                      'total_questions': questionsRows.length,
                                      // optional metadata
                                      'topic_feedback': {
                                        'accuracy': accuracyPercentage,
                                        'subtopic_id': widget.subtopicUuid,
                                      },
                                    });
                                  } catch (_) {
                                    // Don't block UX if analytics insert fails.
                                  }

                                  // Convert questions to JSON-serializable format
                                  final questionsJson = questionsRows
                                      .map((q) => {
                                            'id': q.id,
                                            'content': q.content,
                                            'options': q.options,
                                            'correctOption': q.correctOption,
                                            'difficulty': q.difficulty,
                                          })
                                      .toList();

                                  // Navigate to ResultsPage
                                  context.goNamed(
                                    ResultsPageWidget.routeName,
                                    queryParameters: {
                                      'finalScorePercentage': serializeParam(
                                        accuracyPercentage,
                                        ParamType.double,
                                      ),
                                      'userAnswers': serializeParam(
                                        _model.userAnswers,
                                        ParamType.JSON,
                                      ),
                                      'chapterID': serializeParam(
                                        widget.subtopicUuid,
                                        ParamType.String,
                                      ),
                                      'questions': serializeParam(
                                        questionsJson,
                                        ParamType.JSON,
                                      ),
                                      'accuracyPercentage': serializeParam(
                                        accuracyPercentage,
                                        ParamType.double,
                                      ),
                                    }.withoutNulls,
                                  );
                                },
                                text: 'Submit Test',
                                options: FFButtonOptions(
                                  width: double.infinity,
                                  height: 48.0,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16.0),
                                  color: FlutterFlowTheme.of(context).primary,
                                  textStyle: FlutterFlowTheme.of(context)
                                      .titleSmall
                                      .override(
                                        font: GoogleFonts.interTight(
                                          fontWeight:
                                              FlutterFlowTheme.of(context)
                                                  .titleSmall
                                                  .fontWeight,
                                        ),
                                        color: Colors.white,
                                        letterSpacing: 0.0,
                                      ),
                                  elevation: 2.0,
                                  borderRadius: BorderRadius.circular(8.0),
                                ),
                              ),
                            ).animate().fadeIn(duration: 450.ms).slideY(begin: 0.12, end: 0),
                          ],
                        ),
                      ),
                    ),
              ),
            ),
          ),
        );
      },
    );
  }
}
