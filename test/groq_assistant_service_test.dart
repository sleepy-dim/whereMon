import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:where_money/models/types.dart';
import 'package:where_money/services/groq_assistant_service.dart';

void main() {
  test('Groq key verification checks the selected model', () async {
    final service = GroqAssistantService(
      client: MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/openai/v1/models');
        expect(request.headers['Authorization'], 'Bearer local-test-key');
        return http.Response(
          jsonEncode({
            'data': [
              {'id': GroqAssistantService.model},
            ],
          }),
          200,
        );
      }),
    );
    addTearDown(service.close);

    await service.verifyApiKey('local-test-key');
  });

  test(
    'Groq responses return assistant text and include only provided context',
    () async {
      final service = GroqAssistantService(
        client: MockClient((request) async {
          expect(request.method, 'POST');
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          final prompt = jsonDecode(
            (body['messages'] as List).last['content'] as String,
          ) as Map<String, dynamic>;
          expect(prompt['question'], 'How much did I spend?');
          expect(prompt['financialContext'], {'currency': 'USD'});
          return http.Response(
            jsonEncode({
              'choices': [
                {
                  'message': {'content': 'You spent 42 dollars.'},
                },
              ],
            }),
            200,
          );
        }),
      );
      addTearDown(service.close);

      final answer = await service.answerWithKey(
        apiKey: 'local-test-key',
        question: 'How much did I spend?',
        financialContext: const {'currency': 'USD'},
      );

      expect(answer, 'You spent 42 dollars.');
    },
  );

  test('Groq verification rejects unauthorized keys', () async {
    final service = GroqAssistantService(
      client: MockClient(
        (_) async => http.Response('{"error":"unauthorized"}', 401),
      ),
    );
    addTearDown(service.close);

    await expectLater(
      service.verifyApiKey('invalid-test-key'),
      throwsA(isA<GroqAssistantException>()),
    );
  });

  test('Groq opt-in defaults off and persists when enabled', () {
    expect(const AppSettings().enableGroqAssistant, isFalse);

    final enabled = const AppSettings().copyWith(enableGroqAssistant: true);
    expect(AppSettings.fromJson(enabled.toJson()).enableGroqAssistant, isTrue);
    expect(AppSettings.fromJson({}).enableGroqAssistant, isFalse);
  });
}
