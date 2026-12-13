import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:where_money/main.dart';
import 'package:where_money/models/types.dart';
import 'package:where_money/services/firebase_services.dart';
import 'package:where_money/services/smart_parser.dart';
import 'package:where_money/state/app_state.dart';
import 'package:where_money/utils/formatters.dart';

void main() {
  test('parseSmartInput parses expense dictation and queries', () {
    final expense = parseSmartInput('lunch 25.50');
    expect(expense.isQuery, false);
    expect(expense.type, TransactionType.expense);
    expect(expense.categoryId, 'food');
    expect(expense.amount, 25.5);

    final query = parseSmartInput('How much did I spend on food this month?');
    expect(query.isQuery, true);
    expect(query.queryType, 'spend_category');
    expect(query.queryTarget, 'food');
    expect(query.timePeriod, 'month');
  });

  test('Firebase AI voice output validates transaction details', () {
    final parsed = FirebaseVoiceCommandService.decodeResponse(
      '{"intent":"transaction","amount":18.5,"type":"expense",'
      '"categoryId":"food","note":"coffee","confidence":0.94,'
      '"queryType":null,"queryTarget":null,"timePeriod":"today"}',
      {'food', 'other'},
    );

    expect(parsed['isQuery'], false);
    expect(parsed['amount'], 18.5);
    expect(parsed['categoryId'], 'food');
    expect(parsed['type'], 'expense');
  });

  test('Firebase AI voice output rejects missing transaction amounts', () {
    expect(
      () => FirebaseVoiceCommandService.decodeResponse(
        '{"intent":"transaction","amount":0,"type":"expense",'
        '"categoryId":"food","confidence":0.9}',
        {'food', 'other'},
      ),
      throwsFormatException,
    );
  });

  test('groupTransactionsByDate groups and sums totals', () {
    final groups = groupTransactionsByDate([
      const Transaction(
        id: '1',
        amount: 100,
        type: TransactionType.income,
        categoryId: 'salary',
        date: '2026-12-10',
      ),
      const Transaction(
        id: '2',
        amount: 35,
        type: TransactionType.expense,
        categoryId: 'food',
        date: '2026-12-10',
      ),
    ]);

    expect(groups.length, 1);
    expect(groups.first.totalIncome, 100);
    expect(groups.first.totalExpense, 35);
  });

  testWidgets('WhereMoneyApp boots and renders Home tab after onboarding', (
    tester,
  ) async {
    const notificationsChannel = MethodChannel(
      'dexterous.com/flutter/local_notifications',
    );
    final binaryMessenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    binaryMessenger.setMockMethodCallHandler(notificationsChannel, (
      call,
    ) async {
      switch (call.method) {
        case 'initialize':
          return true;
        case 'pendingNotificationRequests':
          return <Object?>[];
        default:
          return null;
      }
    });
    addTearDown(
      () =>
          binaryMessenger.setMockMethodCallHandler(notificationsChannel, null),
    );

    SharedPreferences.setMockInitialValues({
      'settings': '{"hasSeenOnboarding":true,"theme":"dark","currency":"USD"}',
    });

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppState(),
        child: const WhereMoneyApp(),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('My Wallet'), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsOneWidget);
  });
}
