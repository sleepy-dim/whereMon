import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

class GroqAssistantException implements Exception {
  const GroqAssistantException(this.message);

  final String message;

  @override
  String toString() => message;
}

class GroqAssistantService {
  GroqAssistantService({
    FlutterSecureStorage? storage,
    http.Client? client,
  }) : _storage = storage ?? FlutterSecureStorage(),
       _client = client ?? http.Client();

  static final instance = GroqAssistantService();

  static const model = 'llama-3.3-70b-versatile';
  static const _apiKeyName = 'groq_api_key';
  static final _modelsUri = Uri.https('api.groq.com', '/openai/v1/models');
  static final _chatCompletionsUri =
      Uri.https('api.groq.com', '/openai/v1/chat/completions');

  final FlutterSecureStorage _storage;
  final http.Client _client;

  Future<bool> hasApiKey() async => (await _readApiKey())?.isNotEmpty ?? false;

  Future<void> saveApiKey(String apiKey) async {
    final trimmedKey = apiKey.trim();
    if (trimmedKey.isEmpty) {
      throw const GroqAssistantException('Enter a Groq API key first.');
    }

    try {
      await _storage.write(key: _apiKeyName, value: trimmedKey);
    } on PlatformException {
      throw const GroqAssistantException(
        'Secure storage is unavailable on this device.',
      );
    } on MissingPluginException {
      throw const GroqAssistantException(
        'Secure storage is unavailable on this device.',
      );
    }
  }

  Future<void> deleteApiKey() async {
    try {
      await _storage.delete(key: _apiKeyName);
    } on PlatformException {
      throw const GroqAssistantException(
        'Could not remove the saved key from secure storage.',
      );
    } on MissingPluginException {
      throw const GroqAssistantException(
        'Secure storage is unavailable on this device.',
      );
    }
  }

  Future<void> verifySavedApiKey() async {
    final apiKey = await _readApiKey();
    if (apiKey == null || apiKey.isEmpty) {
      throw const GroqAssistantException('Save a Groq API key first.');
    }
    await verifyApiKey(apiKey);
  }

  Future<void> verifyApiKey(String apiKey) async {
    final trimmedKey = apiKey.trim();
    if (trimmedKey.isEmpty) {
      throw const GroqAssistantException('Enter a Groq API key first.');
    }

    final response = await _send(
      () => _client.get(
        _modelsUri,
        headers: {'Authorization': 'Bearer $trimmedKey'},
      ),
    );
    if (response.statusCode == 401 || response.statusCode == 403) {
      throw const GroqAssistantException(
        'Groq rejected this API key. Check that it is correct.',
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw GroqAssistantException(
        'Groq could not verify the key (HTTP ${response.statusCode}).',
      );
    }

    final modelIds = _decodeModelIds(response.body);
    if (!modelIds.contains(model)) {
      throw GroqAssistantException(
        'The key is valid, but the $model model is not available.',
      );
    }
  }

  Future<String> answer({
    required String question,
    required Map<String, Object?> financialContext,
  }) async {
    final apiKey = await _readApiKey();
    if (apiKey == null || apiKey.isEmpty) {
      throw const GroqAssistantException(
        'Add and verify a Groq API key in Settings to use Groq AI.',
      );
    }
    return answerWithKey(
      apiKey: apiKey,
      question: question,
      financialContext: financialContext,
    );
  }

  Future<String> answerWithKey({
    required String apiKey,
    required String question,
    required Map<String, Object?> financialContext,
  }) async {
    final trimmedKey = apiKey.trim();
    if (trimmedKey.isEmpty) {
      throw const GroqAssistantException('Enter a Groq API key first.');
    }

    final response = await _send(
      () => _client.post(
        _chatCompletionsUri,
        headers: {
          'Authorization': 'Bearer $trimmedKey',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'model': model,
          'temperature': 0.2,
          'max_tokens': 400,
          'messages': [
            {
              'role': 'system',
              'content':
                  'You are the in-app financial assistant. Use only the '
                  'provided financial context. Be concise, use the stated '
                  'currency, and say when the context is insufficient. Do not '
                  'invent transactions or financial values.',
            },
            {
              'role': 'user',
              'content': jsonEncode({
                'question': question,
                'financialContext': financialContext,
              }),
            },
          ],
        }),
      ),
    );

    if (response.statusCode == 401 || response.statusCode == 403) {
      throw const GroqAssistantException(
        'Groq rejected the saved API key. Verify it again in Settings.',
      );
    }
    if (response.statusCode == 429) {
      throw const GroqAssistantException(
        'Groq is rate-limiting requests. Try again later.',
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw GroqAssistantException(
        'Groq could not answer right now (HTTP ${response.statusCode}).',
      );
    }

    return _decodeAnswer(response.body);
  }

  void close() => _client.close();

  Future<String?> _readApiKey() async {
    try {
      return await _storage.read(key: _apiKeyName);
    } on PlatformException {
      throw const GroqAssistantException(
        'Secure storage is unavailable on this device.',
      );
    } on MissingPluginException {
      throw const GroqAssistantException(
        'Secure storage is unavailable on this device.',
      );
    }
  }

  Future<http.Response> _send(
    Future<http.Response> Function() request,
  ) async {
    try {
      return await request().timeout(const Duration(seconds: 20));
    } on TimeoutException {
      throw const GroqAssistantException(
        'Groq took too long to respond. Try again.',
      );
    } on http.ClientException {
      throw const GroqAssistantException(
        'Could not connect to Groq. Check your internet connection.',
      );
    }
  }

  static Set<String> _decodeModelIds(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic> || decoded['data'] is! List) {
        throw const FormatException();
      }

      return (decoded['data'] as List)
          .whereType<Map<String, dynamic>>()
          .map((item) => item['id'])
          .whereType<String>()
          .toSet();
    } on FormatException {
      throw const GroqAssistantException(
        'Groq returned an invalid model list.',
      );
    }
  }

  static String _decodeAnswer(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic> || decoded['choices'] is! List) {
        throw const FormatException();
      }
      final choices = decoded['choices'] as List;
      if (choices.isEmpty ||
          choices.first is! Map<String, dynamic> ||
          (choices.first as Map<String, dynamic>)['message']
              is! Map<String, dynamic>) {
        throw const FormatException();
      }
      final content =
          ((choices.first as Map<String, dynamic>)['message']
                  as Map<String, dynamic>)['content']
              as String?;
      if (content == null || content.trim().isEmpty) {
        throw const FormatException();
      }
      return content.trim();
    } on FormatException {
      throw const GroqAssistantException(
        'Groq returned an unreadable answer.',
      );
    } on TypeError {
      throw const GroqAssistantException(
        'Groq returned an unreadable answer.',
      );
    }
  }
}
