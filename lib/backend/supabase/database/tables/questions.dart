import '../database.dart';

class QuestionsTable extends SupabaseTable<QuestionsRow> {
  @override
  String get tableName => 'questions';

  @override
  QuestionsRow createRow(Map<String, dynamic> data) => QuestionsRow(data);
}

class QuestionsRow extends SupabaseDataRow {
  QuestionsRow(Map<String, dynamic> data) : super(data);

  @override
  SupabaseTable get table => QuestionsTable();

  String get id => getField<String>('id')!;
  set id(String value) => setField<String>('id', value);

  /// FK -> public.subtopics(id)
  String? get subtopicsId => getField<String>('subtopics_id');
  set subtopicsId(String? value) => setField<String>('subtopics_id', value);

  String get content => getField<String>('content')!;
  set content(String value) => setField<String>('content', value);

  dynamic get options => getField<dynamic>('options');
  set options(dynamic value) => setField<dynamic>('options', value);

  String? get correctOption => getField<String>('correct_option');
  set correctOption(String? value) => setField<String>('correct_option', value);

  int? get difficulty => getField<int>('difficulty');
  set difficulty(int? value) => setField<int>('difficulty', value);

  bool? get isCodingQuestion => getField<bool>('is_coding_question');
  set isCodingQuestion(bool? value) =>
      setField<bool>('is_coding_question', value);

  String? get codingTemplate => getField<String>('coding_template');
  set codingTemplate(String? value) =>
      setField<String>('coding_template', value);

  dynamic get testCases => getField<dynamic>('test_cases');
  set testCases(dynamic value) => setField<dynamic>('test_cases', value);

  double? get randomValue => getField<double>('random_value');
  set randomValue(double? value) => setField<double>('random_value', value);
}
