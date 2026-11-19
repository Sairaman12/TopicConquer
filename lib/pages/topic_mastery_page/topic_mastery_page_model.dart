import '/flutter_flow/flutter_flow_util.dart';
import 'topic_mastery_page_widget.dart' show TopicMasteryPageWidget;
import 'package:flutter/material.dart';

class TopicMasteryPageModel extends FlutterFlowModel<TopicMasteryPageWidget> {
  ///  Local state fields for this page.

  ///  State fields for stateful widgets in this page.
  final unfocusNode = FocusNode();

  @override
  void initState(BuildContext context) {}

  @override
  void dispose() {
    unfocusNode.dispose();
  }
}
