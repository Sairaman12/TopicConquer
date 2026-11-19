import 'package:flutter/material.dart';

import '/auth/supabase_auth/auth_util.dart';
import '/backend/supabase/supabase.dart';
import '/flutter_flow/flutter_flow_util.dart';

class AdminCompetitionsPageWidget extends StatefulWidget {
  const AdminCompetitionsPageWidget({super.key});

  static String routeName = 'AdminCompetitionsPage';
  static String routePath = '/adminCompetitions';

  @override
  State<AdminCompetitionsPageWidget> createState() =>
      _AdminCompetitionsPageWidgetState();
}

class _AdminCompetitionsPageWidgetState extends State<AdminCompetitionsPageWidget> {
  bool _checkingAdmin = true;
  bool _isAdmin = false;

  // Subtopics
  List<Map<String, dynamic>> _subtopics = [];
  String? _selectedSubtopicId;
  final TextEditingController _subtopicSearchCtrl = TextEditingController();
  String _subtopicSearchText = '';

  // Form
  String _tier = 'silver';
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  bool _isActive = false;
  DateTime? _startAt;
  DateTime? _endAt;

  bool _saving = false;
  late Future<void> _initFuture;

  @override
  void initState() {
    super.initState();
    _initFuture = _init();
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _subtopicSearchCtrl.dispose();
    super.dispose();
  }

  String _selectedSubtopicName() {
    final id = _selectedSubtopicId;
    if (id == null) return '';
    final match = _subtopics.firstWhere(
      (s) => (s['id']?.toString() ?? '') == id,
      orElse: () => <String, dynamic>{},
    );
    return (match['name'] ?? '').toString();
  }

  Future<void> _openSubtopicPicker() async {
    if (_subtopics.isEmpty) return;

    _subtopicSearchCtrl.clear();
    _subtopicSearchText = '';

    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom,
            ),
            child: StatefulBuilder(
              builder: (ctx, setSheetState) {
                final filtered = _subtopicSearchText.trim().isEmpty
                    ? _subtopics
                    : _subtopics
                        .where((s) => (s['name'] ?? '')
                            .toString()
                            .toLowerCase()
                            .contains(_subtopicSearchText.toLowerCase().trim()))
                        .toList();

                return SizedBox(
                  height: MediaQuery.of(ctx).size.height * 0.75,
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: TextField(
                          controller: _subtopicSearchCtrl,
                          autofocus: true,
                          onChanged: (v) => setSheetState(() => _subtopicSearchText = v),
                          decoration: const InputDecoration(
                            hintText: 'Search subtopics...',
                            prefixIcon: Icon(Icons.search),
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      Expanded(
                        child: filtered.isEmpty
                            ? const Center(child: Text('No matching subtopics.'))
                            : ListView.separated(
                                itemCount: filtered.length,
                                separatorBuilder: (_, __) => const Divider(height: 1),
                                itemBuilder: (ctx, i) {
                                  final s = filtered[i];
                                  final id = s['id']?.toString() ?? '';
                                  final name = (s['name'] ?? 'Unnamed').toString();
                                  final isSelected = id == _selectedSubtopicId;
                                  return ListTile(
                                    title: Text(name),
                                    trailing: isSelected
                                        ? const Icon(Icons.check, color: Colors.green)
                                        : null,
                                    onTap: () => Navigator.of(ctx).pop(id),
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        );
      },
    );

    if (picked != null && mounted) {
      setState(() => _selectedSubtopicId = picked);
    }
  }

  Future<void> _init() async {
    await _checkAdmin();
    if (_isAdmin) {
      await _loadSubtopics();
    }
  }

  Future<void> _checkAdmin() async {
    setState(() {
      _checkingAdmin = true;
    });
    try {
      final uid = currentUserUid;
      if (uid == null || uid.isEmpty) {
        _isAdmin = false;
      } else {
        final res = await SupaFlow.client
            .from('admin_users')
            .select('user_id')
            .eq('user_id', uid)
            .limit(1);
        final list = (res as List);
        _isAdmin = list.isNotEmpty;
      }
    } catch (_) {
      _isAdmin = false;
    } finally {
      if (mounted) {
        setState(() {
          _checkingAdmin = false;
        });
      }
    }
  }

  Future<void> _loadSubtopics() async {
    final res = await SupaFlow.client
        .from('subtopics')
        .select('id,name')
        .order('name', ascending: true)
        .limit(2000);

    _subtopics = (res as List).cast<Map<String, dynamic>>();
    if (_subtopics.isNotEmpty) {
      _selectedSubtopicId ??= _subtopics.first['id']?.toString();
    }
    if (mounted) setState(() {});
  }

  Future<List<Map<String, dynamic>>> _loadCompetitionsForSelectedSubtopic() async {
    if (_selectedSubtopicId == null) return [];
    final nowIso = DateTime.now().toUtc().toIso8601String();

    final res = await SupaFlow.client
        .from('competitions')
        .select()
        .eq('subtopic_id', _selectedSubtopicId!)
        .order('tier', ascending: true)
        .order('start_at', ascending: false)
        .order('created_at', ascending: false);

    final list = (res as List).cast<Map<String, dynamic>>();

    // In admin panel, show all rows (even inactive), so no extra filtering.
    // nowIso is unused but kept if you want later.
    // ignore: unused_local_variable
    final _ = nowIso;

    return list;
  }

  Future<void> _pickDateTime({required bool isStart}) async {
    final initial = isStart ? (_startAt ?? DateTime.now()) : (_endAt ?? DateTime.now());

    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date == null) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null) return;

    final dt = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    setState(() {
      if (isStart) {
        _startAt = dt;
        // Auto suggest end time 3 hours later if not set
        _endAt ??= dt.add(const Duration(hours: 3));
      } else {
        _endAt = dt;
      }
    });
  }

  Future<void> _createCompetition() async {
    if (_selectedSubtopicId == null) return;

    if (_titleCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a title.')),
      );
      return;
    }

    // Weekly-only: ensure window <= 7 days if start/end provided.
    if (_startAt != null && _endAt != null) {
      if (!_endAt!.isAfter(_startAt!)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('End time must be after start time.')),
        );
        return;
      }
      if (_endAt!.difference(_startAt!).inDays > 7) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Competition window must be within 7 days (weekly only).')),
        );
        return;
      }
    }

    setState(() {
      _saving = true;
    });

    try {
      await SupaFlow.client.from('competitions').insert({
        'subtopic_id': _selectedSubtopicId,
        'tier': _tier,
        'title': _titleCtrl.text.trim(),
        'description': _descCtrl.text.trim().isEmpty ? null : _descCtrl.text.trim(),
        'total_questions': 20,
        'duration_minutes': 20,
        'is_active': _isActive,
        'start_at': _startAt?.toUtc().toIso8601String(),
        'end_at': _endAt?.toUtc().toIso8601String(),
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Competition created.')));

      // Reset title/desc but keep subtopic/tier
      _titleCtrl.clear();
      _descCtrl.clear();
      _isActive = false;
      _startAt = null;
      _endAt = null;

      setState(() {});
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Create failed: $e')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _toggleActive(String compId, bool newValue) async {
    try {
      await SupaFlow.client
          .from('competitions')
          .update({'is_active': newValue})
          .eq('id', compId);
      if (mounted) setState(() {});
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Update failed: $e')));
    }
  }

  Future<void> _deleteCompetition(String compId) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete competition?'),
        content: const Text('This will remove it from the app.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(c).pop(false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.of(c).pop(true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true) return;

    try {
      await SupaFlow.client.from('competitions').delete().eq('id', compId);
      if (mounted) setState(() {});
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Delete failed: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin • Competitions'),
      ),
      body: FutureBuilder<void>(
        future: _initFuture,
        builder: (context, snap) {
          if (_checkingAdmin) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!_isAdmin) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Access denied.\n\nTo make yourself admin:\n1) Login once\n2) Copy your auth user id from Supabase → Authentication → Users\n3) Run: INSERT INTO admin_users(user_id) VALUES (\'YOUR_UID\');',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () async {
              await _loadSubtopics();
              setState(() {});
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _buildSubtopicPicker(),
                const SizedBox(height: 12),
                _buildForm(),
                const SizedBox(height: 24),
                const Text(
                  'Existing competitions for selected subtopic',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                FutureBuilder<List<Map<String, dynamic>>>(
                  future: _loadCompetitionsForSelectedSubtopic(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) {
                      return const Padding(
                        padding: EdgeInsets.all(16),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    final comps = snapshot.data ?? [];
                    if (comps.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('No competitions created yet for this subtopic.'),
                      );
                    }

                    return Column(
                      children: comps.map((c) {
                        final id = c['id']?.toString() ?? '';
                        final tier = c['tier']?.toString() ?? '';
                        final title = c['title']?.toString() ?? '';
                        final active = (c['is_active'] as bool?) ?? false;
                        return Card(
                          child: ListTile(
                            title: Text('$title  •  ${tier.toUpperCase()}'),
                            subtitle: Text(
                              'Active: $active\nStart: ${c['start_at'] ?? '—'}\nEnd: ${c['end_at'] ?? '—'}',
                            ),
                            isThreeLine: true,
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Switch(
                                  value: active,
                                  onChanged: (v) => _toggleActive(id, v),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline),
                                  onPressed: () => _deleteCompetition(id),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    );
                  },
                ),
                const SizedBox(height: 24),
                const Text(
                  'Tip: Create a new competition row every week.\nA user can attempt each competition only once.',
                ),
                const SizedBox(height: 40),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSubtopicPicker() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Select Subtopic', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            InkWell(
              onTap: _openSubtopicPicker,
              child: InputDecorator(
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _selectedSubtopicName().isEmpty
                            ? 'Select a subtopic'
                            : _selectedSubtopicName(),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const Icon(Icons.arrow_drop_down),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildForm() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Create weekly competition', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _tier,
              items: const [
                DropdownMenuItem(value: 'silver', child: Text('Silver')),
                DropdownMenuItem(value: 'gold', child: Text('Gold')),
                DropdownMenuItem(value: 'diamond', child: Text('Diamond')),
              ],
              onChanged: (v) => setState(() => _tier = v ?? 'silver'),
              decoration: const InputDecoration(labelText: 'Tier', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _titleCtrl,
              decoration: const InputDecoration(labelText: 'Title', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _descCtrl,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Description (optional)', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _pickDateTime(isStart: true),
                    child: Text(_startAt == null
                        ? 'Pick Start'
                        : 'Start: ${dateTimeFormat('d/M h:mm a', _startAt!)}'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _pickDateTime(isStart: false),
                    child: Text(_endAt == null
                        ? 'Pick End'
                        : 'End: ${dateTimeFormat('d/M h:mm a', _endAt!)}'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Switch(
                  value: _isActive,
                  onChanged: (v) => setState(() => _isActive = v),
                ),
                const Text('Active')
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _saving ? null : _createCompetition,
                child: Text(_saving ? 'Creating...' : 'Create Competition (20Q, 20min)'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
