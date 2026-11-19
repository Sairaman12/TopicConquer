import 'dart:convert';
import 'package:flutter/foundation.dart';

import 'api_manager.dart';

export 'api_manager.dart' show ApiCallResponse;

const _kPrivateApiFunctionName = 'ffPrivateApiCall';

class GetrandomquestionsCall {
  static Future<ApiCallResponse> call({
    String? chapterUuid = '036006ad-fb85-4b97-8f02-495b8f8da621',
    int? questionLimit = 20,
  }) async {
    // Build request body using runtime values.
    final ffApiRequestBody = jsonEncode({
      'chapter_uuid': chapterUuid,
      'question_limit': questionLimit,
    });
    return ApiManager.instance.makeApiCall(
      callName: 'getrandomquestions',
      apiUrl:
          'https://bwpzjfrpelatgggmylhx.supabase.co/rest/v1/rpc/get_random_questions',
      callType: ApiCallType.POST,
      headers: {
        'apikey':
            'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImJ3cHpqZnJwZWxhdGdnZ215bGh4Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzE1MTU5OTgsImV4cCI6MjA4NzA5MTk5OH0.XmarYw5xRsoGE3d_7HKduDJUdP83YChWSHh1vZ6ZoTQ',
        // Supabase REST expects a Bearer token here.
        'Authorization':
            'Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImJ3cHpqZnJwZWxhdGdnZ215bGh4Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzE1MTU5OTgsImV4cCI6MjA4NzA5MTk5OH0.XmarYw5xRsoGE3d_7HKduDJUdP83YChWSHh1vZ6ZoTQ',
        'Content-Type': 'application/json',
      },
      params: {},
      body: ffApiRequestBody,
      bodyType: BodyType.JSON,
      returnBody: true,
      encodeBodyUtf8: false,
      decodeUtf8: false,
      cache: false,
      isStreamingApi: false,
      alwaysAllowBody: false,
    );
  }
}

class ApiPagingParams {
  int nextPageNumber = 0;
  int numItems = 0;
  dynamic lastResponse;

  ApiPagingParams({
    required this.nextPageNumber,
    required this.numItems,
    required this.lastResponse,
  });

  @override
  String toString() =>
      'PagingParams(nextPageNumber: $nextPageNumber, numItems: $numItems, lastResponse: $lastResponse,)';
}

String _toEncodable(dynamic item) {
  return item;
}

String _serializeList(List? list) {
  list ??= <String>[];
  try {
    return json.encode(list, toEncodable: _toEncodable);
  } catch (_) {
    if (kDebugMode) {
      print("List serialization failed. Returning empty list.");
    }
    return '[]';
  }
}

String _serializeJson(dynamic jsonVar, [bool isList = false]) {
  jsonVar ??= (isList ? [] : {});
  try {
    return json.encode(jsonVar, toEncodable: _toEncodable);
  } catch (_) {
    if (kDebugMode) {
      print("Json serialization failed. Returning empty json.");
    }
    return isList ? '[]' : '{}';
  }
}
