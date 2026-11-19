import '../database.dart';

class TopicsTable extends SupabaseTable<TopicsRow> {
  @override
  String get tableName => 'topics';

  @override
  TopicsRow createRow(Map<String, dynamic> data) => TopicsRow(data);
}

class TopicsRow extends SupabaseDataRow {
  TopicsRow(Map<String, dynamic> data) : super(data);

  @override
  SupabaseTable get table => TopicsTable();

  String get id => getField<String>('id')!;
  set id(String value) => setField<String>('id', value);

  String? get chapterId => getField<String>('chapter_id');
  set chapterId(String? value) => setField<String>('chapter_id', value);

  String get name => getField<String>('name')!;
  set name(String value) => setField<String>('name', value);

  DateTime? get createdAt => getField<DateTime>('created_at');
  set createdAt(DateTime? value) => setField<DateTime>('created_at', value);
}
