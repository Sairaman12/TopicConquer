import '/auth/supabase_auth/auth_util.dart';
import '/backend/supabase/supabase.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'topic_mastery_page_model.dart';
export 'topic_mastery_page_model.dart';

class TopicMasteryPageWidget extends StatefulWidget {
  const TopicMasteryPageWidget({super.key});

  static String routeName = 'TopicMasteryPage';
  static String routePath = '/topicMasteryPage';
  @override
  State<TopicMasteryPageWidget> createState() => _TopicMasteryPageWidgetState();
}

class _TopicMasteryPageWidgetState extends State<TopicMasteryPageWidget> {
  late TopicMasteryPageModel _model;

  final scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => TopicMasteryPageModel());
  }

  @override
  void dispose() {
    _model.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _model.unfocusNode.canRequestFocus
          ? FocusScope.of(context).requestFocus(_model.unfocusNode)
          : FocusScope.of(context).unfocus(),
      child: Scaffold(
        key: scaffoldKey,
        backgroundColor: FlutterFlowTheme.of(context).primaryBackground,
        appBar: AppBar(
          backgroundColor: FlutterFlowTheme.of(context).primary,
          automaticallyImplyLeading: true,
          title: Text(
            'Topic Mastery',
            style: FlutterFlowTheme.of(context).headlineMedium.override(
                  font: GoogleFonts.interTight(
                    fontWeight:
                        FlutterFlowTheme.of(context).headlineMedium.fontWeight,
                    fontStyle:
                        FlutterFlowTheme.of(context).headlineMedium.fontStyle,
                  ),
                  color: Colors.white,
                  letterSpacing: 0.0,
                ),
          ),
          actions: const [],
          centerTitle: false,
          elevation: 2.0,
        ),
        body: SafeArea(
          top: true,
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: FutureBuilder<List<TopicMasteryRow>>(
              future: TopicMasteryTable().queryRows(
                queryFn: (q) => q.eq('user_id', currentUserUid),
              ),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return Center(
                    child: SizedBox(
                      width: 50.0,
                      height: 50.0,
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(
                          FlutterFlowTheme.of(context).primary,
                        ),
                      ),
                    ),
                  );
                }

                final masteryRows = snapshot.data!;
                if (masteryRows.isEmpty) {
                  return Center(
                    child: Text(
                      'No mastery data yet. Take some tests first.',
                      style: FlutterFlowTheme.of(context).bodyMedium,
                    ),
                  );
                }

                masteryRows.sort((a, b) =>
                    (b.accuracyPercentage ?? 0).compareTo(a.accuracyPercentage ?? 0));

                return ListView.separated(
                  itemCount: masteryRows.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12.0),
                  itemBuilder: (context, index) {
                    final mastery = masteryRows[index];
                    return FutureBuilder<List<SubtopicsRow>>(
                      future: SubtopicsTable().querySingleRow(
                        queryFn: (q) => q.eq('id', mastery.subtopicsId),
                      ),
                      builder: (context, subtopicSnap) {
                        final chapterName = subtopicSnap.hasData &&
                                subtopicSnap.data!.isNotEmpty
                            ? (subtopicSnap.data!.first.name ?? 'Subtopic')
                            : 'Subtopic';

                        final accuracy = mastery.accuracyPercentage ?? 0;
                        final attempts = mastery.totalAttempts ?? 0;

                        return Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color:
                                FlutterFlowTheme.of(context).secondaryBackground,
                            borderRadius: BorderRadius.circular(12.0),
                            border: Border.all(
                              color: FlutterFlowTheme.of(context).alternate,
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  chapterName,
                                  style: FlutterFlowTheme.of(context)
                                      .titleMedium
                                      .override(
                                        font: GoogleFonts.interTight(
                                          fontWeight: FlutterFlowTheme.of(context)
                                              .titleMedium
                                              .fontWeight,
                                          fontStyle: FlutterFlowTheme.of(context)
                                              .titleMedium
                                              .fontStyle,
                                        ),
                                        letterSpacing: 0.0,
                                      ),
                                ),
                                const SizedBox(height: 8.0),
                                Row(
                                  children: [
                                    Text(
                                      'Score:',
                                      style:
                                          FlutterFlowTheme.of(context).bodyMedium,
                                    ),
                                    const SizedBox(width: 6.0),
                                    Text(
                                      '${accuracy.toStringAsFixed(1)}%',
                                      style: FlutterFlowTheme.of(context)
                                          .bodyMedium
                                          .override(
                                            fontWeight: FontWeight.w600,
                                            letterSpacing: 0.0,
                                          ),
                                    ),
                                    const SizedBox(width: 16.0),
                                    Text(
                                      'Attempts: $attempts',
                                      style:
                                          FlutterFlowTheme.of(context).bodyMedium,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10.0),
                                LinearProgressIndicator(
                                  value: (accuracy.clamp(0, 100)) / 100.0,
                                  minHeight: 8.0,
                                  backgroundColor:
                                      FlutterFlowTheme.of(context).alternate,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
