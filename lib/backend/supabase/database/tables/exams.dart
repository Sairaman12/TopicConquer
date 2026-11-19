import '../database.dart';

class ExamsTable extends SupabaseTable<ExamsRow> {
  @override
  String get tableName => 'exams';

  @override
  ExamsRow createRow(Map<String, dynamic> data) => ExamsRow(data);
}

class ExamsRow extends SupabaseDataRow {
  ExamsRow(Map<String, dynamic> data) : super(data);

  @override
  SupabaseTable get table => ExamsTable();

  String get id => getField<String>('id')!;
  set id(String value) => setField<String>('id', value);

  String get name => getField<String>('name')!;
  set name(String value) => setField<String>('name', value);

  String get category => getField<String>('category')!;
  set category(String value) => setField<String>('category', value);
}
