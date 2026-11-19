import '/backend/supabase/supabase.dart';
import '/auth/supabase_auth/auth_util.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/form_field_controller.dart';
import '/index.dart';
import 'test_page_widget.dart' show TestPageWidget;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TestPageModel extends FlutterFlowModel<TestPageWidget> {
  ///  Local state fields for this page.

  /// Stores the user's selected answer per question id.
  Map<String, dynamic> userAnswers = {};

  int? typeScore = 0;

  List<dynamic> getrandomQuestions = [];
  void addToGetrandomQuestions(dynamic item) => getrandomQuestions.add(item);
  void removeFromGetrandomQuestions(dynamic item) =>
      getrandomQuestions.remove(item);
  void removeAtIndexFromGetrandomQuestions(int index) =>
      getrandomQuestions.removeAt(index);
  void insertAtIndexInGetrandomQuestions(int index, dynamic item) =>
      getrandomQuestions.insert(index, item);
  void updateGetrandomQuestionsAtIndex(int index, Function(dynamic) updateFn) =>
      getrandomQuestions[index] = updateFn(getrandomQuestions[index]);

  ///  State fields for stateful widgets in this page.

  // State field(s) for RadioButton widget.
  FormFieldController<String>? radioButtonValueController;
  // Stores action output result for [Backend Call - Insert Row] action in Button widget.
  TopicMasteryRow? finalScore;

  @override
  void initState(BuildContext context) {}

  @override
  void dispose() {}

  /// Fetch questions for a subtopic - simplified version
  Future<List<QuestionsRow>> fetchUniqueQuestions({
    required String subtopicId,
    required int limit,
  }) async {

// STRICT MODE: return empty if subtopicId is not a valid UUID to prevent mixing questions across topics.
final uuidRegex = RegExp(
  r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[1-5][0-9a-fA-F]{3}-[89abAB][0-9a-fA-F]{3}-[0-9a-fA-F]{12}$',
);
if (!uuidRegex.hasMatch(subtopicId)) {
  debugPrint('Invalid subtopicId: $subtopicId. Returning empty list.');
  return [];
}

    try {
      final prefs = await SharedPreferences.getInstance();
      final uid = currentUserUid;
      final seenKey = 'seen_question_ids_${uid}_$subtopicId';
      final seenIds = prefs.getStringList(seenKey)?.toSet() ?? <String>{};

      debugPrint('=== FETCH QUESTIONS DEBUG ===');
      debugPrint('Subtopic ID: $subtopicId');
      debugPrint('Limit: $limit');
      debugPrint('Seen question ids: ${seenIds.length}');

      debugPrint('Executing query...');
      // Fetch a larger pool, then filter out already-seen questions.
      // This guarantees the user doesn't get the same question again (per device/account)
      // until the pool is exhausted.
      final poolSize = (limit * 25).clamp(limit, 500);
      final pool = await QuestionsTable().queryRows(
        queryFn: (q) => q
            .eq('subtopics_id', subtopicId)
            .order('random_value', ascending: true)
            .limit(poolSize),
      );

      // Prefer unseen questions
      final unseen = pool.where((q) => !seenIds.contains(q.id)).toList();
      unseen.shuffle();

      // --- De-duplicate by normalized question content (within this test) ---
      // Problem observed: same stem appears multiple times with different ids/options
      // e.g., "GST stands for" appearing twice (TB vs AI) in the same test.
      // We must ensure only ONE instance of the same content appears in a single test.
      String normalizeContent(String? raw) {
        if (raw == null) return '';
        var s = raw.trim();

        // Remove leading metadata prefixes like:
        // "Q4. SSC-CGL-GA-SET16-Q0229: <real question text>"
        // IMPORTANT: Do NOT cut on the *last* ':' because many real questions
        // contain ':' (e.g., "... is cited as: [GA-SUPERLATIVES-30]")
        // which would incorrectly reduce the stem to empty and break dedupe.
        // We only strip a prefix if the string looks like it starts with a label/code.
        final looksLikePrefixed = RegExp(r'^(q\s*\d+\s*[\.:\-])', caseSensitive: false)
                .hasMatch(s) ||
            RegExp(r'^[A-Z]{2,}-[A-Z0-9-]{3,}\s*:', caseSensitive: false)
                .hasMatch(s);
        if (looksLikePrefixed) {
          final idx = s.indexOf(':');
          if (idx >= 0 && idx + 1 < s.length) {
            s = s.substring(idx + 1).trim();
          }
        }

        // Remove tags like [PYQ] [AI] [TB]
        s = s.replaceAll(RegExp(r'\[[^\]]*\]'), ' ');

        // Remove common trailing markers like (Q29) or (variant #50)
        s = s.replaceAll(RegExp(r'\(\s*Q\s*\d+\s*\)', caseSensitive: false), ' ');
        s = s.replaceAll(RegExp(r'variant\s*#\s*\d+', caseSensitive: false), ' ');

        // Normalize punctuation/spacing/case
        s = s.toLowerCase();
        s = s.replaceAll(RegExp(r'[^a-z0-9\s]'), ' ');
        s = s.replaceAll(RegExp(r'\s+'), ' ').trim();
        return s;
      }

      // NOTE: De-dup rule (per product requirement):
      // If (content == content) AND (correct_option == correct_option)
      // then treat it as the same question for a single test.
      List<QuestionsRow> pickUniqueByContentAndAnswer(
          List<QuestionsRow> pool, int target) {
        final seenKeys = <String>{};
        final out = <QuestionsRow>[];
        for (final q in pool) {
          final stem = normalizeContent(q.content);
          final ans = (q.correctOption ?? '').toString().trim().toUpperCase();
          // If we can't normalize, fall back to ID uniqueness.
          if (stem.isEmpty) {
            out.add(q);
          } else {
            final key = '$stem|$ans';
            if (seenKeys.add(key)) {
              out.add(q);
            }
          }
          if (out.length >= target) break;
        }
        return out;
      }

      // IMPORTANT: We do NOT reset the seen list automatically.
      // This guarantees the user always gets UNIQUE questions across attempts
      // until the subtopic question pool is exhausted.
      // If the pool is exhausted, we simply return fewer questions.
      final selected = pickUniqueByContentAndAnswer(unseen, limit);

      // Persist selected ids as seen
      final updatedSeen = <String>{...seenIds, ...selected.map((q) => q.id)};
      await prefs.setStringList(seenKey, updatedSeen.toList());

      debugPrint('Query completed. Selected questions: ${selected.length}');

      if (selected.isNotEmpty) {
        debugPrint('First selected question content: ${selected.first.content}');
      } else {
        // NEVER do a "global fallback" (it causes wrong questions for other exams).
        debugPrint('No questions found for this subtopic. Returning empty list.');
        return [];
      }

      debugPrint('=== END FETCH QUESTIONS DEBUG ===');
      debugPrint('=== END FETCH QUESTIONS DEBUG ===');
      return selected;
    } catch (e) {
      debugPrint('FATAL ERROR in fetchUniqueQuestions: $e');
      return [];
    }
  }

  /// Additional helper methods.
  String? get radioButtonValue => radioButtonValueController?.value;
}
