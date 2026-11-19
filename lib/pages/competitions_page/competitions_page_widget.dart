import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '/backend/supabase/supabase.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/utils_app_error_helper.dart';

class _CompetitionsData {
  const _CompetitionsData({
    required this.competitions,
    required this.weekTestCount,
    required this.monthTestCount,
  });

  final List<Map<String, dynamic>> competitions;
  final int weekTestCount;
  final int monthTestCount;
}

class _Eligibility {
  const _Eligibility(this.isEligible, this.reason);

  final bool isEligible;
  final String reason;
}

class CompetitionsPageWidget extends StatefulWidget {
  const CompetitionsPageWidget({
    super.key,
    this.subtopicUuid,
    this.subtopicName,
  });

  static String routeName = 'CompetitionsPage';
  static String routePath = '/competitionsPage';

  /// If null, this page shows all currently active competitions across all
  /// subtopics (used by the Home-page Competitions icon).
  /// If provided, it filters competitions to that subtopic.
  final String? subtopicUuid;
  final String? subtopicName;

  @override
  State<CompetitionsPageWidget> createState() => _CompetitionsPageWidgetState();
}

class _CompetitionsPageWidgetState extends State<CompetitionsPageWidget> {
  late Future<_CompetitionsData> _future;

  @override
  void initState() {
    super.initState();
    _future = _loadData();
  }

  Future<_CompetitionsData> _loadData() async {
    // Safety: finalize any expired attempts for the current user
    // (server-side safety net; function will be created via SQL)
    try {
      await SupaFlow.client.rpc('finalize_expired_competitions');
    } catch (_) {
      // ignore if RPC not deployed yet
    }

    final nowIso = DateTime.now().toUtc().toIso8601String();

    // Include subtopic name (requires FK competitions.subtopic_id -> subtopics.id)
    // NOTE: `postgrest` builder types differ between versions. Some versions
    // return a TransformBuilder from `select()` which doesn't expose `.eq()` at
    // the static type level. Using `dynamic` keeps this compatible.
    dynamic query = SupaFlow.client
        .from('competitions')
        .select(
            'id,tier,title,total_questions,duration_minutes,subtopic_id,start_at,end_at,subtopics:subtopics(name)')
        .eq('is_active', true)
        .or('start_at.is.null,start_at.lte.$nowIso')
        .or('end_at.is.null,end_at.gte.$nowIso')
        .order('tier', ascending: true)
        .order('start_at', ascending: false);

    if (widget.subtopicUuid != null && widget.subtopicUuid!.isNotEmpty) {
      query = query.eq('subtopic_id', widget.subtopicUuid!);
    }

    final res = await query;
    final comps = (res as List).cast<Map<String, dynamic>>();

    // Eligibility counts
    final uid = SupaFlow.client.auth.currentUser?.id;
    int weekCount = 0;
    int monthCount = 0;
    if (uid != null) {
      try {
        final weekStart = DateTime.now().toUtc().subtract(const Duration(days: 7));
        final monthStart = DateTime.now().toUtc().subtract(const Duration(days: 30));

        // NOTE: supabase_flutter v2+ `select()` does not accept FetchOptions as a
        // positional argument. To keep compatibility and avoid SDK differences,
        // we simply fetch IDs and count locally.
        final weekRes = await SupaFlow.client
            .from('test_results')
            .select('id')
            .eq('user_id', uid)
            .gte('created_at', weekStart.toIso8601String());
        weekCount = (weekRes as List).length;

        final monthRes = await SupaFlow.client
            .from('test_results')
            .select('id')
            .eq('user_id', uid)
            .gte('created_at', monthStart.toIso8601String());
        monthCount = (monthRes as List).length;
      } catch (_) {
        // ignore
      }
    }

    return _CompetitionsData(
      competitions: comps,
      weekTestCount: weekCount,
      monthTestCount: monthCount,
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = (widget.subtopicUuid == null || widget.subtopicUuid!.isEmpty)
        ? 'Competitions'
        : (widget.subtopicName == null
            ? 'Competitions'
            : 'Competitions • ${widget.subtopicName}');

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
      ),
      body: FutureBuilder<_CompetitionsData>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: const FriendlyErrorState(title: 'Unable to load this page'),
              ),
            );
          }
          final data = snapshot.data;
          final comps = data?.competitions ?? [];
          final weekCount = data?.weekTestCount ?? 0;
          final monthCount = data?.monthTestCount ?? 0;
          if (comps.isEmpty) {
            return const Center(
              child: Text('No active competitions right now.'),
            );
          }

          List<Map<String, dynamic>> byTier(String tier) =>
              comps.where((c) => (c['tier'] ?? '').toString() == tier).toList();

          Widget section(String heading, String tier) {
            final items = byTier(tier);
            if (items.isEmpty) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    heading,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...items.map(
                    (c) => Card(
                      child: ListTile(
                        title: Text((c['title'] ?? heading).toString()),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_subtitleForCompetition(c)),
                            const SizedBox(height: 6),
                            _eligibilityChip(
                              tier: (c['tier'] ?? '').toString(),
                              weekCount: weekCount,
                              monthCount: monthCount,
                            ),
                          ],
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Top 10 Leaderboard',
                              icon: const Icon(Icons.emoji_events_outlined),
                              onPressed: () {
                                final compId = c['id']?.toString();
                                if (compId == null) return;
                                context.pushNamed(
                                  'CompetitionLeaderboardPage',
                                  queryParameters: {'competitionId': compId},
                                );
                              },
                            ),
                            const Icon(Icons.chevron_right),
                          ],
                        ),
                        onTap: () async {
                          await _startCompetition(c);
                        },
                      ),
                    ),
                  ),
                ],
              ),
            );
          }

          return ListView(
            children: [
              section('Silver Competition', 'silver'),
              section('Gold Competition', 'gold'),
              section('Diamond Competition', 'diamond'),
            ],
          );
        },
      ),
    );
  }

  Widget _eligibilityChip({
    required String tier,
    required int weekCount,
    required int monthCount,
  }) {
    // Eligibility removed: competitions are open to all users.
    return Row(
      children: [
        Chip(
          visualDensity: VisualDensity.compact,
          label: const Text('Open'),
          backgroundColor: Colors.blue.withOpacity(0.12),
          labelStyle: TextStyle(
            color: Colors.blue[800],
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  String _subtitleForCompetition(Map<String, dynamic> c) {
    final q = (c['total_questions'] ?? 20).toString();
    final mins = (c['duration_minutes'] ?? 20).toString();

    // Countdown (till competition end)
    String? endsIn;
    final endAtRaw = c['end_at'];
    if (endAtRaw != null) {
      try {
        final endAt = DateTime.parse(endAtRaw.toString()).toLocal();
        final diff = endAt.difference(DateTime.now());
        if (diff.isNegative) {
          endsIn = 'Ended';
        } else {
          final totalMinutes = diff.inMinutes;
          final days = totalMinutes ~/ (60 * 24);
          final hours = (totalMinutes % (60 * 24)) ~/ 60;
          final minutes = totalMinutes % 60;
          if (days > 0) {
            endsIn = 'Ends in ${days}d ${hours}h';
          } else if (hours > 0) {
            endsIn = 'Ends in ${hours}h ${minutes}m';
          } else {
            endsIn = 'Ends in ${minutes}m';
          }
        }
      } catch (_) {
        // ignore parsing failures
      }
    }

    // subtopics:subtopics(name)
    String? subtopicName;
    final sub = c['subtopics'];
    if (sub is Map<String, dynamic>) {
      subtopicName = sub['name']?.toString();
    }

    final parts = <String>[
      'Questions: $q',
      'Duration: $mins min',
    ];

    if (endsIn != null && endsIn.isNotEmpty) {
      parts.insert(0, endsIn);
    }

    // Only show subtopic label when browsing all competitions (home page).
    if ((widget.subtopicUuid == null || widget.subtopicUuid!.isEmpty) &&
        subtopicName != null &&
        subtopicName.isNotEmpty) {
      parts.insert(0, 'Topic: $subtopicName');
    }

    return parts.join(' • ');
  }

  Future<void> _startCompetition(Map<String, dynamic> comp) async {
    final compId = comp['id']?.toString();
    if (compId == null) return;

    try {
      final attemptId = await SupaFlow.client
          .rpc('start_competition_attempt', params: {'p_competition_id': compId});

      if (!mounted) return;
      // Use pushNamed (not goNamed) so users can navigate back.
      context.pushNamed(
        'CompetitionTestPage',
        queryParameters: {'attemptId': attemptId.toString()},
      );
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString().contains('already')
          ? 'You can attempt this competition only once.'
          : 'Unable to start competition.\n$e';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(msg)));
    }
  }
}