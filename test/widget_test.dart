import 'dart:convert';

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
import 'package:where_money/theme/app_theme.dart';
import 'package:where_money/utils/formatters.dart';
import 'package:where_money/widgets/health_score_widget.dart';

void mockNotifications() {
  const notificationsChannel = MethodChannel(
    'dexterous.com/flutter/local_notifications',
  );
  final binaryMessenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  AndroidFlutterLocalNotificationsPlugin.registerWith();
  binaryMessenger.setMockMethodCallHandler(notificationsChannel, (call) async {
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
    () => binaryMessenger.setMockMethodCallHandler(notificationsChannel, null),
  );
}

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

  test('local assistant understands spending analysis and budget commands', () {
    final breakdown = parseSmartInput('What did I spend money on this month?');
    expect(breakdown.isQuery, true);
    expect(breakdown.queryType, 'spend_breakdown');

    final budget = parseSmartInput('Set food budget to 500');
    expect(budget.isBudgetUpdate, true);
    expect(budget.categoryId, 'food');
    expect(budget.amount, 500);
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

  testWidgets('health score waits for financial data', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HealthScoreWidget(
            transactions: const [],
            categories: const [],
            debts: const [],
            balance: 0,
            palette: AppPalette.dark,
          ),
        ),
      ),
    );

    expect(find.text('45'), findsNothing);
    expect(
      find.text(
        'Add transactions, a budget, or a debt to see your financial health score.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('WhereMoneyApp boots and renders Home tab after onboarding', (
    tester,
  ) async {
    mockNotifications();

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
    expect(find.text('Account'), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsOneWidget);

    await tester.tap(find.text('Account'));
    await tester.pumpAndSettle();
    expect(find.text('Cloud backup'), findsOneWidget);
    expect(find.text('Connect Google account'), findsOneWidget);
  });

  testWidgets('first launch shows the onboarding introduction', (tester) async {
    mockNotifications();
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppState(),
        child: const WhereMoneyApp(),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Welcome to Where Money'), findsOneWidget);
  });

  testWidgets(
    'money assistant answers spending and updates category budgets locally',
    (tester) async {
      mockNotifications();
      SharedPreferences.setMockInitialValues({
        'settings':
            '{"hasSeenOnboarding":true,"theme":"dark","currency":"USD"}',
      });

      final state = AppState();
      addTearDown(state.dispose);
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: state,
          child: const MaterialApp(home: SizedBox.shrink()),
        ),
      );
      await tester.pumpAndSettle();

      final today = formatDateForInput(DateTime.now());
      state.transactions = [
        Transaction(
          id: 'food-expense',
          amount: 25,
          type: TransactionType.expense,
          categoryId: 'food',
          date: today,
          note: 'Private merchant memo',
        ),
        Transaction(
          id: 'travel-expense',
          amount: 12.5,
          type: TransactionType.expense,
          categoryId: 'transportation',
          date: today,
        ),
      ];

      expect(
        state.processSmartInput('What did I spend money on this month?'),
        isNull,
      );
      expect(state.smartMessages.last.text, contains('Food'));
      expect(state.smartMessages.last.text, contains('Transportation'));

      const fallbackQuestion = 'What did I spend money on?';
      state.addSmartUserMessage(fallbackQuestion);
      state.processSmartResult(
        fallbackQuestion,
        parseSmartInput(fallbackQuestion, categories: state.categories),
        userMessageAlreadyAdded: true,
      );
      expect(
        state.smartMessages
            .where((message) => message.isUser && message.text == fallbackQuestion)
            .length,
        1,
      );

      final financialContext = jsonEncode(state.groqFinancialContext());
      expect(financialContext, contains('"totalExpenses":37.5'));
      expect(financialContext, isNot(contains('food-expense')));
      expect(financialContext, isNot(contains('Private merchant memo')));

      expect(state.processSmartInput('Set food budget to 500'), isNull);
      expect(
        state.categories.firstWhere((category) => category.id == 'food').budget,
        500,
      );
      expect(state.smartMessages.last.text, contains('monthly budget set'));
    },
  );
}
