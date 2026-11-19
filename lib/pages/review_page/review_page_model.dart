import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/form_field_controller.dart';
import 'review_page_widget.dart' show ReviewPageWidget;
import 'package:flutter/material.dart';

class ReviewPageModel extends FlutterFlowModel<ReviewPageWidget> {
  ///  Local state fields for this page.

  dynamic userAnswers;

  int? typeScore = 0;

  ///  State fields for stateful widgets in this page.

  // State field(s) for RadioButton widget.
  FormFieldController<String>? radioButtonValueController;

  @override
  void initState(BuildContext context) {}

  @override
  void dispose() {}

  /// Additional helper methods.
  String? get radioButtonValue => radioButtonValueController?.value;
}
