import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';


import '/backend/supabase/supabase.dart';
import '/utils_app_error_helper.dart';

class CompetitionLeaderboardPageWidget extends StatefulWidget {
  const CompetitionLeaderboardPageWidget({
    super.key,
    required this.competitionId,
  });

  static String routeName = 'CompetitionLeaderboardPage';
  static String routePath = '/competitionLeaderboard';

  final String competitionId;

  @override
  State<CompetitionLeaderboardPageWidget> createState() =>
      _CompetitionLeaderboardPageWidgetState();
}

class _CompetitionLeaderboardPageWidgetState
    extends State<CompetitionLeaderboardPageWidget> {
  late Future<_LeaderboardData> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_LeaderboardData> _load() async {
    // Top 10 rankers
    final rows = await SupaFlow.client
        .from('competition_attempts')
        .select('user_id, score, correct_count, wrong_count, created_at, submitted_at')
        .eq('competition_id', widget.competitionId)
        .eq('status', 'submitted')
        .order('score', ascending: false)
        .limit(200);

    final attempts = (rows as List).cast<Map<String, dynamic>>();

    // Tie-breaker: if score is same, less time taken ranks higher.
    attempts.sort((a, b) {
      final sa = (a['score'] ?? 0) as num;
      final sb = (b['score'] ?? 0) as num;
      final cmpScore = sb.compareTo(sa);
      if (cmpScore != 0) return cmpScore;

      final ca = a['created_at'];
      final cb = b['created_at'];
      final saAt = a['submitted_at'];
      final sbAt = b['submitted_at'];

      Duration da = const Duration(days: 9999);
      Duration db = const Duration(days: 9999);
      try {
        if (ca != null && saAt != null) {
          da = DateTime.parse(saAt.toString())
              .difference(DateTime.parse(ca.toString()));
        }
      } catch (_) {}
      try {
        if (cb != null && sbAt != null) {
          db = DateTime.parse(sbAt.toString())
              .difference(DateTime.parse(cb.toString()));
        }
      } catch (_) {}

      return da.compareTo(db);
    });

    final top10 = attempts.take(10).toList();
    final userIds = top10
        .map((r) => r['user_id']?.toString())
        .whereType<String>()
        .where((s) => s.isNotEmpty)
        .toSet()
        .toList();

    final names = <String, String>{};
    if (userIds.isNotEmpty) {
      try {
        final profs = await SupaFlow.client
            .from('user_profiles')
            .select('id, full_name')
            .inFilter('id', userIds);
        for (final p in (profs as List)) {
          final id = p['id']?.toString();
          if (id == null) continue;
          names[id] = (p['full_name'] ?? 'User').toString();
        }
      } catch (_) {
        // If RLS/columns not available, fall back to showing user ids.
      }
    }

    return _LeaderboardData(attempts: top10, userNamesById: names);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Leaderboard')),
      body: FutureBuilder<_LeaderboardData>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return FriendlyErrorState(title: 'Unable to load data', error: snapshot.error);
          }
          final data = snapshot.data;
          final rows = data?.attempts ?? const <Map<String, dynamic>>[];
          final names = data?.userNamesById ?? const <String, String>{};
          if (rows.isEmpty) {
            return Column(
              children: [
                const Expanded(
                  child: Center(child: Text('No submissions yet.')),
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () => context.goNamed('HomePage'),
                        child: const Text('Go to Home'),
                      ),
                    ),
                  ),
                ),
              ],
            );
          }
          return Column(
            children: [
              Expanded(
                child: ListView.separated(
                  itemCount: rows.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final r = rows[index];
                    final uid = r['user_id']?.toString() ?? '';
                    final displayName = (uid.isNotEmpty && names.containsKey(uid))
                        ? names[uid]!
                        : (uid.isNotEmpty ? 'User ${uid.substring(0, 6)}' : 'User');
                    return ListTile(
                      leading: CircleAvatar(child: Text('${index + 1}')),
                      title: Text(displayName),
                      subtitle: Text(
                        'Score: ${r['score'] ?? 0} • Correct: ${r['correct_count'] ?? 0} • Wrong: ${r['wrong_count'] ?? 0}',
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
                      onPressed: () => context.goNamed('HomePage'),
                      child: const Text('Go to Home'),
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

class _LeaderboardData {
  const _LeaderboardData({
    required this.attempts,
    required this.userNamesById,
  });

  final List<Map<String, dynamic>> attempts;
  final Map<String, String> userNamesById;
}