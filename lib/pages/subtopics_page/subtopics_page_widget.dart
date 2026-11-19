import '/backend/supabase/supabase.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import 'package:flutter/material.dart';
import 'subtopics_page_model.dart';
import '/index.dart';
import '/utils_app_error_helper.dart';
export 'subtopics_page_model.dart';

class SubtopicsPageWidget extends StatefulWidget {
  const SubtopicsPageWidget({super.key, required this.topicId, this.topicName, required this.chapterId, this.chapterName});
  final String topicId;
  final String? topicName;
  final String chapterId;
  final String? chapterName;
  static String routeName = 'SubtopicsPage';
  static String routePath = '/subtopicsPage';
  @override
  State<SubtopicsPageWidget> createState() => _SubtopicsPageWidgetState();
}

class _SubtopicsPageWidgetState extends State<SubtopicsPageWidget> {
  late SubtopicsPageModel _model;
  final scaffoldKey = GlobalKey<ScaffoldState>();
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchText = '';

  @override
  void initState() { super.initState(); _model = createModel(context, () => SubtopicsPageModel()); }
  @override
  void dispose() { _searchCtrl.dispose(); _model.dispose(); super.dispose(); }

  Future<List<SubtopicsRow>> _loadSubtopics() {
    return SubtopicsTable().queryRows(queryFn: (q) => q.eq('topic_id', widget.topicId).order('name'));
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        key: scaffoldKey,
        appBar: AppBar(title: Text(widget.topicName ?? 'Subtopics')),
        body: SafeArea(
          top: true,
          child: FutureBuilder<List<SubtopicsRow>>(
            future: _loadSubtopics(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const FriendlyErrorState(title: 'Unable to load subtopics');
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final rows = snapshot.data ?? [];
              final filtered = _searchText.trim().isEmpty
                  ? rows
                  : rows.where((s) => s.name.toLowerCase().contains(_searchText.toLowerCase().trim())).toList();
              if (rows.isEmpty) {
                return const FriendlyErrorState(title: 'No subtopics available right now');
              }
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: TextField(
                      controller: _searchCtrl,
                      onChanged: (v) => setState(() => _searchText = v),
                      decoration: InputDecoration(
                        hintText: 'Search subtopics...',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: _searchText.isEmpty ? null : IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () { _searchCtrl.clear(); setState(() => _searchText = ''); },
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: filtered.isEmpty
                        ? const FriendlyErrorState(title: 'No matching subtopics found')
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                            itemCount: filtered.length,
                            itemBuilder: (context, index) {
                              final st = filtered[index];
                              return Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(color: const Color(0xFFD8E1F0), width: 1.2),
                                ),
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                                  leading: Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF5F3FF),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(color: const Color(0xFFE6DDFF)),
                                    ),
                                    child: const Icon(Icons.library_books_rounded, color: Color(0xFF7C3AED)),
                                  ),
                                  title: Text(st.name, style: FlutterFlowTheme.of(context).titleMedium),
                                  subtitle: const Text('Start topic-wise practice'),
                                  trailing: IconButton(
                                    tooltip: 'Start Test',
                                    icon: const Icon(Icons.play_arrow_rounded),
                                    onPressed: () {
                                      context.pushNamed(
                                        TestPageWidget.routeName,
                                        queryParameters: {
                                          'subtopicUuid': serializeParam(st.id, ParamType.String),
                                        }.withoutNulls,
                                      );
                                    },
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
