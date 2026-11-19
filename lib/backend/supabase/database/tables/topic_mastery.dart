import '../database.dart';

class TopicMasteryTable extends SupabaseTable<TopicMasteryRow> {
  @override
  String get tableName => 'topic_mastery';

  @override
  TopicMasteryRow createRow(Map<String, dynamic> data) => TopicMasteryRow(data);
}

class TopicMasteryRow extends SupabaseDataRow {
  TopicMasteryRow(Map<String, dynamic> data) : super(data);

  @override
  SupabaseTable get table => TopicMasteryTable();

  String get userId => getField<String>('user_id')!;
  set userId(String value) => setField<String>('user_id', value);

  /// FK -> public.subtopics(id)
  String get subtopicsId => getField<String>('subtopics_id')!;
  set subtopicsId(String value) => setField<String>('subtopics_id', value);

  double? get accuracyPercentage => getField<double>('accuracy_percentage');
  set accuracyPercentage(double? value) =>
      setField<double>('accuracy_percentage', value);

  int? get totalAttempts => getField<int>('total_attempts');
  set totalAttempts(int? value) => setField<int>('total_attempts', value);
}
