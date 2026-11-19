import '/flutter_flow/flutter_flow_icon_button.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:convert';
import 'package:flutter_animate/flutter_animate.dart';
import 'review_page_model.dart';
export 'review_page_model.dart';

class ReviewPageWidget extends StatefulWidget {
  const ReviewPageWidget({
    super.key,
    required this.chapterID,
    required this.userAnswers,
    this.accuracyPercentage = 0.0,
    this.questions,
  });

  final String? chapterID;
  final dynamic userAnswers;
  final double? accuracyPercentage;
  final dynamic questions;

  static String routeName = 'ReviewPage';
  static String routePath = '/reviewPage';

  @override
  State<ReviewPageWidget> createState() => _ReviewPageWidgetState();
}

class _ReviewPageWidgetState extends State<ReviewPageWidget> {
  late ReviewPageModel _model;

  final scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => ReviewPageModel());
  }

  @override
  void dispose() {
    _model.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Parse `options` from DB/Test payloads.
    List<String> parseOptions(dynamic raw) {
      if (raw == null) return <String>[];

      if (raw is List) {
        return raw
            .map((e) => e?.toString() ?? '')
            .map((s) => s.trim())
            .where((s) => s.isNotEmpty)
            .toList();
      }

      if (raw is Map) {
        final map = raw.map((k, v) => MapEntry(k.toString(), v));
        const labels = ['A', 'B', 'C', 'D', 'E', 'F'];
        final out = <String>[];
        for (final l in labels) {
          final foundKey = map.keys
              .cast<String>()
              .firstWhere((k) => k.trim().toUpperCase() == l, orElse: () => '');
          if (foundKey.isNotEmpty) {
            final s = (map[foundKey]?.toString() ?? '').trim();
            if (s.isNotEmpty) out.add(s);
          }
        }
        if (out.isEmpty) {
          for (final v in map.values) {
            final s = (v?.toString() ?? '').trim();
            if (s.isNotEmpty) out.add(s);
          }
        }
        return out;
      }

      if (raw is String) {
        final s0 = raw.trim();
        if (s0.isEmpty) return <String>[];

        if (s0.startsWith('[') || s0.startsWith('{')) {
          try {
            final decoded = jsonDecode(s0);
            return parseOptions(decoded);
          } catch (_) {}
        }

        var s = s0;
        for (final l in ['A', 'B', 'C', 'D', 'E', 'F']) {
          s = s.replaceAll(
            RegExp('${l}\\s*[\\)\\.:\\-]\\s*', caseSensitive: false),
            '\\n',
          );
        }

        List<String> parts = s.split(RegExp(r'\\r?\\n'));
        parts = parts.map((p) => p.trim()).where((p) => p.isNotEmpty).toList();

        if (parts.length <= 1) {
          final alt = s0.contains('||')
              ? s0.split('||')
              : (s0.contains('|') ? s0.split('|') : <String>[s0]);
          parts = alt.map((p) => p.trim()).where((p) => p.isNotEmpty).toList();
        }

        parts = parts
            .map((p) =>
                p.replaceFirst(RegExp(r'^[A-Fa-f]\\s*[\\)\\.:\\-]\\s*'), '').trim())
            .where((p) => p.isNotEmpty)
            .toList();

        return parts;
      }

      return <String>[];
    }

    // Get performance feedback based on accuracy percentage
    String getPerformanceFeedback(double? accuracy) {
      if (accuracy == null) return '';
      if (accuracy >= 75) {
        return 'Outstanding! 🎉 Excellent performance!';
      } else if (accuracy >= 50) {
        return 'Good! You did well, keep practicing!';
      } else {
        return 'Keep Improving! 💪 Practice more to master this topic.';
      }
    }

    // Convert questions JSON to list (cap to 20 to match TestPage)
    List<dynamic> questionsList = [];
    if (widget.questions != null) {
      try {
        if (widget.questions is String) {
          questionsList = jsonDecode(widget.questions) as List<dynamic>;
        } else if (widget.questions is List) {
          questionsList = widget.questions as List<dynamic>;
        }
      } catch (e) {
        questionsList = [];
      }
    }
    if (questionsList.length > 20) {
      questionsList = questionsList.take(20).toList();
    }

    // Convert userAnswers to Map
    Map<String, dynamic> userAnswersMap = {};
    if (widget.userAnswers != null) {
      try {
        if (widget.userAnswers is String) {
          userAnswersMap = jsonDecode(widget.userAnswers) as Map<String, dynamic>;
        } else if (widget.userAnswers is Map) {
          userAnswersMap = widget.userAnswers as Map<String, dynamic>;
        }
      } catch (e) {
        userAnswersMap = {};
      }
    }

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
          leading: FlutterFlowIconButton(
            borderColor: Colors.transparent,
            borderRadius: 30.0,
            borderWidth: 1.0,
            buttonSize: 60.0,
            icon: Icon(
              Icons.arrow_back_rounded,
              color: Colors.white,
              size: 30.0,
            ),
            onPressed: () async {
              context.pop();
            },
          ),
          title: Text(
            'Review Answers',
            style: FlutterFlowTheme.of(context).headlineMedium.override(
                  font: GoogleFonts.interTight(
                    fontWeight: FlutterFlowTheme.of(context)
                        .headlineMedium
                        .fontWeight,
                    fontStyle: FlutterFlowTheme.of(context)
                        .headlineMedium
                        .fontStyle,
                  ),
                  color: Colors.white,
                  fontSize: 22.0,
                  letterSpacing: 0.0,
                  fontWeight: FlutterFlowTheme.of(context)
                      .headlineMedium
                      .fontWeight,
                  fontStyle:
                      FlutterFlowTheme.of(context).headlineMedium.fontStyle,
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
                  FlutterFlowTheme.of(context).primary.withOpacity(0.08),
                  FlutterFlowTheme.of(context).primaryBackground,
                ],
              ),
            ),
            child: SingleChildScrollView(
              child: Column(
              mainAxisSize: MainAxisSize.max,
              children: [
                // Performance Feedback Section
                Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: FlutterFlowTheme.of(context).secondaryBackground,
                      borderRadius: BorderRadius.circular(12.0),
                      border: Border.all(
                        color: (widget.accuracyPercentage ?? 0.0) >= 75
                            ? Colors.green
                            : (widget.accuracyPercentage ?? 0.0) >= 50
                                ? Colors.orange
                                : Colors.red,
                        width: 2.0,
                      ),
                    ),
                    padding: EdgeInsets.all(16.0),
                    child: Column(
                      children: [
                        Text(
                          'Score: ${(widget.accuracyPercentage ?? 0.0).toStringAsFixed(1)}%',
                          style: FlutterFlowTheme.of(context)
                              .headlineSmall
                              .override(
                                font: GoogleFonts.inter(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                        ),
                        SizedBox(height: 12.0),
                        Text(
                          getPerformanceFeedback(widget.accuracyPercentage),
                          textAlign: TextAlign.center,
                          style: FlutterFlowTheme.of(context).bodyLarge,
                        ),
                      ],
                    ),
                  ).animate().fadeIn(duration: 450.ms).slideY(begin: 0.12, end: 0),
                ),
                // Questions Section
                ...List.generate(questionsList.length, (index) {
                  final question = questionsList[index];
                  final questionId = question['id']?.toString() ?? index.toString();
                  final userAnswer = userAnswersMap[questionId];

                  // Parse options
                  final options = parseOptions(question['options']);

                  // Support both snake_case (DB) and camelCase (TestPage payload)
                  final correctOption =
                      (question['correctOption'] ?? question['correct_option'] ?? '')
                          .toString();
                  final isCorrect =
                      (userAnswer?.toString().toUpperCase().trim() ?? '') ==
                      correctOption.toUpperCase().trim();

                  return Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                    child: Material(
                      color: Colors.transparent,
                      elevation: 1.0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8.0),
                      ),
                      child: Container(
                        decoration: BoxDecoration(
                          color: FlutterFlowTheme.of(context).secondaryBackground,
                          borderRadius: BorderRadius.circular(8.0),
                          border: Border.all(
                            color: isCorrect ? Colors.green : Colors.red,
                            width: 2.0,
                          ),
                        ),
                        padding: EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Question Number and Status
                            Row(
                              children: [
                                Text(
                                  'Q${index + 1}',
                                  style: FlutterFlowTheme.of(context)
                                      .labelSmall
                                      .override(
                                        font: GoogleFonts.inter(
                                          fontWeight: FontWeight.bold,
                                        ),
                                        fontSize: 12.0,
                                      ),
                                ),
                                SizedBox(width: 8.0),
                                Expanded(
                                  child: Text(
                                    isCorrect ? '✓ Correct' : '✗ Incorrect',
                                    style: FlutterFlowTheme.of(context)
                                        .labelSmall
                                        .override(
                                          color: isCorrect
                                              ? Colors.green
                                              : Colors.red,
                                          fontWeight: FontWeight.bold,
                                        ),
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 12.0),
                            // Question Content
                            Text(
                              question['content'] ?? 'No content',
                              style: FlutterFlowTheme.of(context)
                                  .bodyMedium
                                  .override(
                                    font: GoogleFonts.inter(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                            ),
                            SizedBox(height: 12.0),
                            // Correct Answer Display
                            Container(
                              decoration: BoxDecoration(
                                color: const Color.fromARGB(25, 76, 175, 80),
                                borderRadius: BorderRadius.circular(8.0),
                                border: Border.all(
                                  color: Colors.green,
                                  width: 1.5,
                                ),
                              ),
                              padding: EdgeInsets.all(12.0),
                              child: Row(
                                children: [
                                  Container(
                                    width: 28.0,
                                    height: 28.0,
                                    decoration: BoxDecoration(
                                      color: Colors.green,
                                      borderRadius: BorderRadius.circular(4.0),
                                    ),
                                    child: Center(
                                      child: Text(
                                        correctOption.toUpperCase(),
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14.0,
                                        ),
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: 12.0),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Correct Answer',
                                          style: TextStyle(
                                            color: Colors.green,
                                            fontSize: 12.0,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        SizedBox(height: 4.0),
                                        Text(
                                          () {
                                            try {
                                              if (options.isEmpty || correctOption.isEmpty) {
                                                return 'N/A';
                                              }
                                              final optionChar = correctOption.toString().toUpperCase().trim();
                                              if (optionChar.length != 1) {
                                                return 'N/A';
                                              }
                                              final index = optionChar.codeUnitAt(0) - 65; // A=0, B=1, C=2, D=3
                                              if (index >= 0 && index < options.length) {
                                                return options[index].toString();
                                              }
                                              return 'N/A';
                                            } catch (e) {
                                              debugPrint('Error getting correct answer: $e');
                                              debugPrint('correctOption: $correctOption, options: $options');
                                              return 'N/A';
                                            }
                                          }(),
                                          style: FlutterFlowTheme.of(context).bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(height: 12.0),
                            ...List.generate(options.length, (optionIndex) {
                              final optionLabel =
                                  String.fromCharCode(65 + optionIndex); // A, B, C, D
                              final isUserAnswer = userAnswer?.toUpperCase() == optionLabel;
                              final isCorrectAnswer =
                                  correctOption.toUpperCase() == optionLabel;
                              final isWrongAnswer =
                                  isUserAnswer && userAnswer?.toUpperCase() != correctOption.toUpperCase();

                              return Padding(
                                padding: EdgeInsets.symmetric(vertical: 4.0),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: isCorrectAnswer
                                        ? const Color.fromARGB(25, 76, 175, 80)
                                        : isWrongAnswer
                                            ? const Color.fromARGB(25, 244, 67, 54)
                                            : Colors.transparent,
                                    borderRadius: BorderRadius.circular(6.0),
                                    border: Border.all(
                                      color: isCorrectAnswer
                                          ? Colors.green
                                          : isWrongAnswer
                                              ? Colors.red
                                              : const Color.fromARGB(76, 158, 158, 158),
                                      width: 1.5,
                                    ),
                                  ),
                                  padding: EdgeInsets.all(12.0),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 32.0,
                                        height: 32.0,
                                        decoration: BoxDecoration(
                                          color: isCorrectAnswer
                                              ? Colors.green
                                              : isWrongAnswer
                                                  ? Colors.red
                                                  : FlutterFlowTheme.of(context)
                                                      .primary,
                                          borderRadius:
                                              BorderRadius.circular(6.0),
                                        ),
                                        child: Center(
                                          child: Text(
                                            optionLabel,
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ),
                                      SizedBox(width: 12.0),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              options[optionIndex],
                                              style: FlutterFlowTheme.of(
                                                      context)
                                                  .bodySmall,
                                            ),
                                            if (isCorrectAnswer)
                                              Padding(
                                                padding: EdgeInsets.only(
                                                    top: 4.0),
                                                child: Text(
                                                  'Correct Answer',
                                                  style: TextStyle(
                                                    color: Colors.green,
                                                    fontSize: 11.0,
                                                    fontWeight:
                                                        FontWeight.w600,
                                                  ),
                                                ),
                                              ),
                                            if (isUserAnswer &&
                                                !isCorrectAnswer)
                                              Padding(
                                                padding: EdgeInsets.only(
                                                    top: 4.0),
                                                child: Text(
                                                  'Your Answer',
                                                  style: TextStyle(
                                                    color: Colors.red,
                                                    fontSize: 11.0,
                                                    fontWeight:
                                                        FontWeight.w600,
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    ),
                  ).animate().fadeIn(duration: 350.ms, delay: (30 * index).ms).slideY(begin: 0.10, end: 0);
                }),
                // Go to Home Button
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: ElevatedButton(
                    onPressed: () {
                      context.goNamed('HomePage');
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                          FlutterFlowTheme.of(context).secondary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 32.0,
                        vertical: 16.0,
                      ),
                      minimumSize: Size(double.infinity, 50.0),
                    ),
                    child: Text(
                      'Go to Home',
                      style: FlutterFlowTheme.of(context)
                          .labelLarge
                          .override(
                            color: Colors.white,
                          ),
                    ),
                  ).animate().fadeIn(duration: 600.ms).slideY(begin: 0.20, end: 0),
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

