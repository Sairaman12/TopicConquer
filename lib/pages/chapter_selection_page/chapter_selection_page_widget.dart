import '/backend/supabase/supabase.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/index.dart';
import 'package:flutter/material.dart';
import 'chapter_selection_page_model.dart';
import '/utils_app_error_helper.dart';
export 'chapter_selection_page_model.dart';

class ChapterSelectionPageWidget extends StatefulWidget {
  const ChapterSelectionPageWidget({super.key, required this.examID});

  final String examID;
  static String routeName = 'ChapterSelectionPage';
  static String routePath = '/chapterSelectionPage';

  @override
  State<ChapterSelectionPageWidget> createState() => _ChapterSelectionPageWidgetState();
}

class _ChapterSelectionPageWidgetState extends State<ChapterSelectionPageWidget> {
  late ChapterSelectionPageModel _model;
  final scaffoldKey = GlobalKey<ScaffoldState>();
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchText = '';

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => ChapterSelectionPageModel());
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _model.dispose();
    super.dispose();
  }

  Future<List<ChaptersRow>> _loadChapters() {
    return ChaptersTable().queryRows(
      queryFn: (q) => q.eq('exam_id', widget.examID).order('name'),
    );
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
      child: const SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Chapters',
              style: TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.w800,
              ),
            ),
            SizedBox(height: 6),
            Text(
              'Choose a chapter to continue topic-wise practice.',
              style: TextStyle(color: Colors.white70, fontSize: 14),
            ),
          ],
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
      child: Scaffold(
        key: scaffoldKey,
        backgroundColor: FlutterFlowTheme.of(context).primaryBackground,
        body: Column(
          children: [
            _sectionHeader(),
            Expanded(
              child: FutureBuilder<List<ChaptersRow>>(
                future: _loadChapters(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return FriendlyErrorState(title: 'Unable to load chapters', error: snapshot.error);
                  }
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final rows = snapshot.data ?? [];
                  final filtered = _searchText.trim().isEmpty
                      ? rows
                      : rows.where((c) => c.name.toLowerCase().contains(_searchText.toLowerCase().trim())).toList();

                  if (rows.isEmpty) {
                    return const FriendlyErrorState(title: 'No chapters available right now');
                  }

                  return Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                        child: TextField(
                          controller: _searchCtrl,
                          onChanged: (v) => setState(() => _searchText = v),
                          decoration: InputDecoration(
                            hintText: 'Search chapters...',
                            prefixIcon: const Icon(Icons.search),
                            suffixIcon: _searchText.isEmpty
                                ? null
                                : IconButton(
                                    icon: const Icon(Icons.close),
                                    onPressed: () {
                                      _searchCtrl.clear();
                                      setState(() => _searchText = '');
                                    },
                                  ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: filtered.isEmpty
                            ? const FriendlyErrorState(title: 'No matching chapters found')
                            : ListView.builder(
                                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                                itemCount: filtered.length,
                                itemBuilder: (context, index) {
                                  final chapter = filtered[index];
                                  return Container(
                                    margin: const EdgeInsets.only(bottom: 12),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(18),
                                      border: Border.all(color: const Color(0xFFD8E1F0), width: 1.2),
                                      boxShadow: const [
                                        BoxShadow(
                                          color: Color(0x0A000000),
                                          blurRadius: 14,
                                          offset: Offset(0, 6),
                                        ),
                                      ],
                                    ),
                                    child: ListTile(
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                      leading: Container(
                                        padding: const EdgeInsets.all(10),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFEFF4FF),
                                          borderRadius: BorderRadius.circular(12),
                                          border: Border.all(color: const Color(0xFFD7E5FF)),
                                        ),
                                        child: const Icon(Icons.menu_book_rounded, color: Color(0xFF5B73F2)),
                                      ),
                                      title: Text(
                                        chapter.name,
                                        style: FlutterFlowTheme.of(context).titleMedium.override(fontWeight: FontWeight.w700),
                                      ),
                                      subtitle: const Text('Open topics'),
                                      trailing: const Icon(Icons.chevron_right_rounded),
                                      onTap: () {
                                        context.pushNamed(
                                          TopicsPageWidget.routeName,
                                          queryParameters: {
                                            'chapterId': serializeParam(chapter.id, ParamType.String),
                                            'chapterName': serializeParam(chapter.name, ParamType.String),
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
          ],
        ),
      ),
    );
  }
}
