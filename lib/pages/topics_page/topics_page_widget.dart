// Automatic FlutterFlow imports
import '/backend/supabase/supabase.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import 'package:flutter/material.dart';
import '/index.dart';
import 'topics_page_model.dart';
import '/utils_app_error_helper.dart';
export 'topics_page_model.dart';

class TopicsPageWidget extends StatefulWidget {
  const TopicsPageWidget({super.key, required this.chapterId, this.chapterName});
  final String chapterId;
  final String? chapterName;
  static String routeName = 'TopicsPage';
  static String routePath = '/topicsPage';
  @override
  State<TopicsPageWidget> createState() => _TopicsPageWidgetState();
}

class _TopicsPageWidgetState extends State<TopicsPageWidget> {
  late TopicsPageModel _model;
  final scaffoldKey = GlobalKey<ScaffoldState>();
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchText = '';

  @override
  void initState() { super.initState(); _model = createModel(context, () => TopicsPageModel()); }
  @override
  void dispose() { _searchCtrl.dispose(); _model.dispose(); super.dispose(); }

  Future<List<TopicsRow>> _loadTopics() {
    return TopicsTable().queryRows(queryFn: (q) => q.eq('chapter_id', widget.chapterId).order('name'));
  }


  Widget _sectionHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF5B73F2), Color(0xFF25C4F6)],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(24),
          bottomRight: Radius.circular(24),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IconButton(
              onPressed: () => context.pop(),
              icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
              style: IconButton.styleFrom(
                backgroundColor: Colors.white24,
                minimumSize: const Size(44, 44),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Topics',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    widget.chapterName ?? 'Choose a topic to continue chapter-wise practice.',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        key: scaffoldKey,
        body: Column(
          children: [
            _sectionHeader(),
            Expanded(
              child: SafeArea(
          top: false,
          child: FutureBuilder<List<TopicsRow>>(
            future: _loadTopics(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const FriendlyErrorState(title: 'Unable to load topics');
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final rows = snapshot.data ?? [];
              final filtered = _searchText.trim().isEmpty
                  ? rows
                  : rows.where((t) => t.name.toLowerCase().contains(_searchText.toLowerCase().trim())).toList();
              if (rows.isEmpty) {
                return const FriendlyErrorState(title: 'No topics available right now');
              }
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: TextField(
                      controller: _searchCtrl,
                      onChanged: (v) => setState(() => _searchText = v),
                      decoration: InputDecoration(
                        hintText: 'Search topics...',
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
                        ? const FriendlyErrorState(title: 'No matching topics found')
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                            itemCount: filtered.length,
                            itemBuilder: (context, index) {
                              final topic = filtered[index];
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
                                      color: const Color(0xFFEFF4FF),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(color: const Color(0xFFD7E5FF)),
                                    ),
                                    child: const Icon(Icons.topic_rounded, color: Color(0xFF5B73F2)),
                                  ),
                                  title: Text(
                                    topic.name,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: FlutterFlowTheme.of(context).titleMedium.override(fontWeight: FontWeight.w700),
                                  ),
                                  subtitle: Text(widget.chapterName ?? 'Open subtopics'),
                                  trailing: const Icon(Icons.chevron_right_rounded),
                                  onTap: () {
                                    context.pushNamed(
                                      SubtopicsPageWidget.routeName,
                                      queryParameters: {
                                        'topicId': serializeParam(topic.id, ParamType.String),
                                        'topicName': serializeParam(topic.name, ParamType.String),
                                        'chapterId': serializeParam(widget.chapterId, ParamType.String),
                                        'chapterName': serializeParam(widget.chapterName, ParamType.String),
                                      }.withoutNulls,
                                    );
                                  },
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
          ],
        ),
      ),
    );
  }
}
