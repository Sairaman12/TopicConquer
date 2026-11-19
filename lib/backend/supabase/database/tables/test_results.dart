import '../database.dart';

class TestResultsTable extends SupabaseTable<TestResultsRow> {
  @override
  String get tableName => 'test_results';

  @override
  TestResultsRow createRow(Map<String, dynamic> data) => TestResultsRow(data);
}

class TestResultsRow extends SupabaseDataRow {
  TestResultsRow(Map<String, dynamic> data) : super(data);

  @override
  SupabaseTable get table => TestResultsTable();

  String get id => getField<String>('id')!;
  set id(String value) => setField<String>('id', value);

  String? get userId => getField<String>('user_id');
  set userId(String? value) => setField<String>('user_id', value);

  int get score => getField<int>('score')!;
  set score(int value) => setField<int>('score', value);

  int get totalQuestions => getField<int>('total_questions')!;
  set totalQuestions(int value) => setField<int>('total_questions', value);

  dynamic get topicFeedback => getField<dynamic>('topic_feedback');
  set topicFeedback(dynamic value) =>
      setField<dynamic>('topic_feedback', value);

  DateTime? get createdAt => getField<DateTime>('created_at');
  set createdAt(DateTime? value) => setField<DateTime>('created_at', value);
}
