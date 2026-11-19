import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';

import '/backend/supabase/supabase.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/services/admob_service.dart';
import '/utils_app_error_helper.dart';

class CompetitionTestPageWidget extends StatefulWidget {
  const CompetitionTestPageWidget({super.key, required this.attemptId});

  static String routeName = 'CompetitionTestPage';
  static String routePath = '/competitionTest';

  final String attemptId;

  @override
  State<CompetitionTestPageWidget> createState() =>
      _CompetitionTestPageWidgetState();
}

class _CompetitionTestPageWidgetState extends State<CompetitionTestPageWidget> {
  late Future<void> _initFuture;

  List<Map<String, dynamic>> _questions = [];
  Map<String, String> _selected = {}; // question_id -> option key

  DateTime? _expiresAt;
  Timer? _timer;
  int _remainingSeconds = 0;
  bool _submitting = false;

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
    _initFuture = _loadAttempt();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _loadAttempt() async {
    // Load attempt meta
    final attempt = await SupaFlow.client
        .from('competition_attempts')
        .select('expires_at, competition_id, status')
        .eq('id', widget.attemptId)
        .single();

    final status = (attempt['status'] ?? '').toString();
    _expiresAt = DateTime.parse(attempt['expires_at']).toLocal();

    // If already submitted/expired, go directly to review
    if (status != 'running') {
      if (mounted) {
        context.goNamed(
          'CompetitionReviewPage',
          queryParameters: {'attemptId': widget.attemptId},
        );
      }
      return;
    }

    // Load locked questions for this attempt
    final rows = await SupaFlow.client
        .from('competition_attempt_questions')
        .select(
            'order_index, questions:question_id(id, content, options, correct_option)')
        .eq('attempt_id', widget.attemptId)
        .order('order_index', ascending: true);

    // De-duplicate within this attempt by (content, correct_option) to avoid
    // showing the same question multiple times if the questions table contains
    // duplicates.
    final seen = <String>{};
    final deduped = <Map<String, dynamic>>[];
    for (final r in (rows as List)) {
      final q = (r['questions'] as Map<String, dynamic>);
      final key = '${q['content'] ?? ''}||${q['correct_option'] ?? ''}';
      if (seen.add(key)) {
        deduped.add(q);
      }
    }
    _questions = deduped;

    // Preload existing answers (if user resumes)
    final ansRows = await SupaFlow.client
        .from('competition_attempt_answers')
        .select('question_id, selected_option')
        .eq('attempt_id', widget.attemptId);
    for (final a in (ansRows as List)) {
      final qid = a['question_id']?.toString();
      final sel = a['selected_option']?.toString();
      if (qid != null && sel != null) {
        _selected[qid] = sel;
      }
    }

    _startTimer();
  }

  void _startTimer() {
    final expiresAt = _expiresAt;
    if (expiresAt == null) return;
    _remainingSeconds = expiresAt.difference(DateTime.now()).inSeconds;
    if (_remainingSeconds < 0) _remainingSeconds = 0;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) async {
      if (!mounted) return;
      setState(() {
        _remainingSeconds--;
        if (_remainingSeconds < 0) _remainingSeconds = 0;
      });

      if (_remainingSeconds == 0) {
        t.cancel();
        await _timeUpAndSubmit();
      }
    });
  }

  Future<void> _timeUpAndSubmit() async {
    if (_submitting) return;
    _submitting = true;

    // Show popup then go
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: const Text('Time Up'),
        content: const Text('Your competition is being submitted...'),
      ),
    );

    await Future.delayed(const Duration(seconds: 2));

    try {
      await SupaFlow.client
          .rpc('submit_competition_attempt', params: {'p_attempt_id': widget.attemptId});
    } catch (_) {
      // even if this fails due to offline, server-side finalize will handle later
    }

    if (mounted) {
      Navigator.of(context, rootNavigator: true).pop();
      context.goNamed(
        'CompetitionReviewPage',
        queryParameters: {'attemptId': widget.attemptId},
      );
    }

    _submitting = false;
  }

  Future<void> _selectOption(String questionId, String optionKey,
      String correctOption) async {
    setState(() {
      _selected[questionId] = optionKey;
    });

    // upsert answer
    final sel = optionKey.toString().trim().toLowerCase();
    final corr = correctOption.toString().trim().toLowerCase();
    final isCorrect = sel == corr;
    await SupaFlow.client.from('competition_attempt_answers').upsert({
      'attempt_id': widget.attemptId,
      'question_id': questionId,
      'selected_option': optionKey,
      'is_correct': isCorrect,
    });
  }

  String _formatTime(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Competition Test'),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Center(
              child: Text(
                _formatTime(_remainingSeconds),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
      body: FutureBuilder<void>(
        future: _initFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return FriendlyErrorState(title: 'Unable to load data', error: snapshot.error);
          }
          if (_questions.isEmpty) {
            return const Center(child: Text('No questions found.'));
          }

          return Column(
            children: [
              Expanded(
                child: ListView.builder(
                  itemCount: _questions.length,
                  itemBuilder: (context, index) {
                    final q = _questions[index];
                    final qid = q['id'].toString();
                    final selected = _selected[qid];
                    final correct = (q['correct_option'] ?? '').toString();
                    final options = _asMap(q['options']);

                    Widget optionTile(String key, String? text) {
                      final isSelected = selected == key;
                      return Card(
                        child: ListTile(
                          title: Text(text ?? ''),
                          leading: CircleAvatar(
                            child: Text(key.toUpperCase()),
                          ),
                          tileColor:
                              isSelected ? Colors.blue.withOpacity(0.15) : null,
                          onTap: () async {
                            await _selectOption(qid, key, correct);
                          },
                        ),
                      );
                    }

                    return Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Q${index + 1}. ${q['content']}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          optionTile('a', options['a']?.toString()),
                          optionTile('b', options['b']?.toString()),
                          optionTile('c', options['c']?.toString()),
                          optionTile('d', options['d']?.toString()),
                        ],
                      ),
                    );
                  },
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _submitting
                          ? null
                          : () async {
                              // AdMob: show interstitial before competition results (skip for premium).
                              await AdMobService.instance
                                  .showInterstitialIfAllowed();
                              await _timeUpAndSubmit();
                            },
                      child: const Text('Submit Competition'),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}