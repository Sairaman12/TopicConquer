import '../database.dart';

class SubtopicsTable extends SupabaseTable<SubtopicsRow> {
  @override
  String get tableName => 'subtopics';

  @override
  SubtopicsRow createRow(Map<String, dynamic> data) => SubtopicsRow(data);
}

class SubtopicsRow extends SupabaseDataRow {
  SubtopicsRow(Map<String, dynamic> data) : super(data);

  @override
  SupabaseTable get table => SubtopicsTable();

  String get id => getField<String>('id')!;
  set id(String value) => setField<String>('id', value);

  String? get topicId => getField<String>('topic_id');
  set topicId(String? value) => setField<String>('topic_id', value);

  String get name => getField<String>('name')!;
  set name(String value) => setField<String>('name', value);

  DateTime? get createdAt => getField<DateTime>('created_at');
  set createdAt(DateTime? value) => setField<DateTime>('created_at', value);
}
