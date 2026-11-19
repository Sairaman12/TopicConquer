import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '/backend/supabase/supabase.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/services/admob_service.dart';
import '/utils_app_error_helper.dart';

class CompetitionReviewPageWidget extends StatefulWidget {
  const CompetitionReviewPageWidget({super.key, required this.attemptId});

  static String routeName = 'CompetitionReviewPage';
  static String routePath = '/competitionReview';

  final String attemptId;

  @override
  State<CompetitionReviewPageWidget> createState() =>
      _CompetitionReviewPageWidgetState();
}

class _CompetitionReviewPageWidgetState extends State<CompetitionReviewPageWidget> {
  late Future<Map<String, dynamic>> _future;

  NativeAd? _nativeAd;
  bool _nativeLoaded = false;

  Map<String, dynamic> _asMap(dynamic v) {
    // `options` is stored as jsonb in Supabase. Depending on the client,
    // it can arrive as Map, String (JSON), or null.
    Map<String, dynamic> asMap;
    if (v == null) {
      asMap = <String, dynamic>{};
    } else if (v is Map<String, dynamic>) {
      asMap = v;
    } else if (v is String) {
      try {
        final decoded = jsonDecode(v);
        asMap = decoded is Map<String, dynamic>
            ? decoded
            : <String, dynamic>{};
      } catch (_) {
        asMap = <String, dynamic>{};
      }
    } else {
      asMap = <String, dynamic>{};
    }

    // Normalize option keys so both {"A": "..."} and {"a": "..."} work.
    final normalized = <String, dynamic>{};
    asMap.forEach((key, value) {
      final k = key.toString().trim().toLowerCase();
      normalized[k] = value;
    });
    return normalized;
  }

  @override
  void initState() {
    super.initState();
    _future = _load();

    // Native ad for competition review page (skip for premium).
    AdMobService.instance.createNativeAd(onLoaded: () {
      if (!mounted) return;
      setState(() => _nativeLoaded = true);
    }).then((ad) => _nativeAd = ad);
  }

  @override
  void dispose() {
    _nativeAd?.dispose();
    super.dispose();
  }

  Future<Map<String, dynamic>> _load() async {
    final attempt = await SupaFlow.client
        .from('competition_attempts')
        .select('competition_id, score, correct_count, wrong_count, attempted_count')
        .eq('id', widget.attemptId)
        .single();

    final qRows = await SupaFlow.client
        .from('competition_attempt_questions')
        .select(
            'order_index, questions:question_id(id, content, options, correct_option)')
        .eq('attempt_id', widget.attemptId)
        .order('order_index', ascending: true);
    // De-duplicate by (content, correct_option) for safety.
    final seen = <String>{};
    final questions = <Map<String, dynamic>>[];
    for (final r in (qRows as List)) {
      final q = (r['questions'] as Map<String, dynamic>);
      final key = '${q['content'] ?? ''}||${q['correct_option'] ?? ''}';
      if (seen.add(key)) {
        questions.add(q);
      }
    }

    final aRows = await SupaFlow.client
        .from('competition_attempt_answers')
        .select('question_id, selected_option, is_correct')
        .eq('attempt_id', widget.attemptId);

    final answers = <String, Map<String, dynamic>>{};
    for (final r in (aRows as List)) {
      answers[r['question_id'].toString()] = {
        'selected': r['selected_option']?.toString(),
        'is_correct': r['is_correct'] == true,
      };
    }

    return {
      'attempt': attempt,
      'questions': questions,
      'answers': answers,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Competition Review'),
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return FriendlyErrorState(title: 'Unable to load data', error: snapshot.error);
          }

          final data = snapshot.data!;
          final attempt = data['attempt'] as Map<String, dynamic>;
          final questions = (data['questions'] as List).cast<Map<String, dynamic>>();
          final answers = (data['answers'] as Map<String, dynamic>);

          final score = attempt['score'] ?? 0;
          final correct = attempt['correct_count'] ?? 0;
          final wrong = attempt['wrong_count'] ?? 0;
          final attempted = attempt['attempted_count'] ?? 0;

          return ListView(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Score: $score',
                            style: const TextStyle(
                                fontSize: 18, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 6),
                        Text('Attempted: $attempted / ${questions.length}'),
                        Text('Correct: $correct'),
                        Text('Wrong: $wrong'),
                        const SizedBox(height: 10),
                        Text('Scoring: +4 correct, -1 wrong',
                            style: TextStyle(
                                color: Colors.grey.shade700, fontSize: 12)),
                        const SizedBox(height: 10),
                        ElevatedButton(
                          onPressed: () async {
                            // AdMob: rewarded before leaderboard (skip for premium).
                            await AdMobService.instance.showRewardedIfAllowed();
                            final compId = attempt['competition_id'].toString();
                            // Use pushNamed so users can go back to the review page.
                            context.pushNamed(
                              'CompetitionLeaderboardPage',
                              queryParameters: {'competitionId': compId},
                            );
                          },
                          child: const Text('View Leaderboard'),
                        )
                      ],
                    ),
                  ),
                ),
              ),
              if (_nativeLoaded && _nativeAd != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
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
                ),
              if (_nativeLoaded && _nativeAd != null) const SizedBox(height: 8),
              ...List.generate(questions.length, (index) {
                final q = questions[index];
                final qid = q['id'].toString();
                final ans = (answers[qid] as Map?)?.cast<String, dynamic>();
                final selected = ans?['selected']?.toString().trim().toLowerCase();
                final correctOpt = (q['correct_option'] ?? '').toString().trim().toLowerCase();
                final options = _asMap(q['options']);

                Widget optionRow(String key, String? text) {
                  final isCorrect = key.toLowerCase() == correctOpt;
                  final isSelected = key.toLowerCase() == (selected ?? '');
                  Color? bg;
                  if (isCorrect) bg = Colors.green.withOpacity(0.15);
                  if (isSelected && !isCorrect) bg = Colors.red.withOpacity(0.12);
                  return Container(
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: bg,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 26,
                          child: Text(key.toUpperCase(),
                              style: const TextStyle(fontWeight: FontWeight.bold)),
                        ),
                        const SizedBox(width: 8),
                        Expanded(child: Text(text ?? '')),
                        const SizedBox(width: 8),
                        if (isCorrect)
                          const Icon(Icons.check_circle, size: 18, color: Colors.green),
                        if (isSelected && !isCorrect)
                          const Icon(Icons.cancel, size: 18, color: Colors.red),
                      ],
                    ),
                  );
                }

                return Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Q${index + 1}. ${q['content']}',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 10),
                          optionRow('a', options['a']?.toString()),
                          optionRow('b', options['b']?.toString()),
                          optionRow('c', options['c']?.toString()),
                          optionRow('d', options['d']?.toString()),
                          const SizedBox(height: 8),
                          Text(
                            selected == null
                                ? 'Not answered'
                                : 'Your answer: ${selected.toUpperCase()} | Correct: ${correctOpt.toUpperCase()}',
                            style: TextStyle(color: Colors.grey.shade700),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
              const SizedBox(height: 24),
            ],
          );
        },
      ),
    );
  }
}