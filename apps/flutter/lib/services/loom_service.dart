import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/loom_item.dart';

class LoomResult {
  const LoomResult({required this.summary, required this.items});
  final String summary;
  final List<LoomItem> items;
}

class LoomService {
  LoomService({required this.baseUrl, http.Client? client})
      : _client = client ?? http.Client();
  final String baseUrl;
  final http.Client _client;

  Future<LoomResult> analyze(String text) async {
    final url = Uri.parse('$baseUrl/api/loom/analyze');
    debugPrint('LOOM request URL: $url');
    final response = await _client
        .post(
          url,
          headers: {'content-type': 'application/json'},
          body: jsonEncode({'text': text, 'timezone': 'Europe/Ljubljana'}),
        )
        .timeout(const Duration(seconds: 45));

    final rawBody = utf8.decode(response.bodyBytes);
    debugPrint('LOOM response status: ${response.statusCode}');
    final body = jsonDecode(rawBody) as Map<String, dynamic>;
    if (response.statusCode != 200) {
      throw Exception(body['error'] ?? 'LOOM request failed.');
    }
    return LoomResult(
      summary: body['summary'] as String,
      items: (body['items'] as List)
          .map((item) => LoomItem.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }
}
