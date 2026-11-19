import '../database.dart';

class ChaptersTable extends SupabaseTable<ChaptersRow> {
  @override
  String get tableName => 'chapters';

  @override
  ChaptersRow createRow(Map<String, dynamic> data) => ChaptersRow(data);
}

class ChaptersRow extends SupabaseDataRow {
  ChaptersRow(Map<String, dynamic> data) : super(data);

  @override
  SupabaseTable get table => ChaptersTable();

  String get id => getField<String>('id')!;
  set id(String value) => setField<String>('id', value);

  String? get examId => getField<String>('exam_id');
  set examId(String? value) => setField<String>('exam_id', value);

  String get name => getField<String>('name')!;
  set name(String value) => setField<String>('name', value);

  String get subject => getField<String>('subject')!;
  set subject(String value) => setField<String>('subject', value);
}
