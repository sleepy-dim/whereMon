import '../models/types.dart';

class SmartParseResult {
  final double amount;
  final TransactionType type;
  final String categoryId;
  final String note;
  final double confidence;
  final bool isQuery;
  final String? queryType; // 'spend_category' | 'spend_total' | 'balance' | 'budget_status'
  final String? queryTarget;
  final String? timePeriod; // 'today' | 'week' | 'month' | 'year' | 'all'

  const SmartParseResult({
    required this.amount,
    required this.type,
    required this.categoryId,
    required this.note,
    required this.confidence,
    required this.isQuery,
    this.queryType,
    this.queryTarget,
    this.timePeriod,
  });
}

const Map<String, List<String>> _categoryKeywords = {
  'food': [
    'food', 'lunch', 'dinner', 'breakfast', 'meal', 'restaurant',
    'groceries', 'snack', 'coffee', 'cafe', 'drink', 'burger', 'pizza'
  ],
  'transport': [
    'transport', 'taxi', 'uber', 'bus', 'train', 'ticket', 'gas',
    'fuel', 'petrol', 'parking', 'flight'
  ],
  'shopping': [
    'shopping', 'bought', 'buy', 'purchase', 'clothes', 'shoes', 'amazon', 'mall'
  ],
  'entertainment': [
    'movie', 'cinema', 'game', 'fun', 'party', 'netflix', 'subscription', 'spotify'
  ],
  'home': [
    'rent', 'bill', 'electric', 'water', 'internet', 'wifi', 'house', 'cleaning'
  ],
  'health': [
    'doctor', 'medicine', 'pill', 'hospital', 'clinic', 'gym', 'sport', 'fitness'
  ],
  'education': ['book', 'course', 'class', 'school', 'tuition'],
  'salary': ['salary', 'wage', 'paycheck', 'earned', 'income'],
  'gift': ['gift', 'present', 'donation'],
};

SmartParseResult parseSmartInput(String text) {
  final lower = text.toLowerCase().trim();

  const queryPhrases = [
    'how much',
    'what is',
    'am i',
    'did i',
    'show me',
    "what's",
    'whats',
  ];
  final isQuery =
      queryPhrases.any((p) => lower.startsWith(p)) || lower.endsWith('?');

  if (isQuery) {
    String? queryType;
    String? queryTarget;
    String timePeriod = 'month';

    if (lower.contains('balance') ||
        lower.contains('total money') ||
        lower.contains('left in my account')) {
      queryType = 'balance';
    } else if (lower.contains('budget') || lower.contains('on track')) {
      queryType = 'budget_status';
    } else if (lower.contains('spent') ||
        lower.contains('spend') ||
        lower.contains('cost')) {
      for (final entry in _categoryKeywords.entries) {
        if (entry.value.any((k) => lower.contains(k))) {
          queryType = 'spend_category';
          queryTarget = entry.key;
          break;
        }
      }
      queryType ??= 'spend_total';
    } else {
      queryType = 'balance';
    }

    if (lower.contains('today')) {
      timePeriod = 'today';
    } else if (lower.contains('this week') || lower.contains('the week')) {
      timePeriod = 'week';
    } else if (lower.contains('this year') || lower.contains('the year')) {
      timePeriod = 'year';
    } else if (lower.contains('all time') || lower.contains('ever')) {
      timePeriod = 'all';
    }

    return SmartParseResult(
      amount: 0,
      type: TransactionType.expense,
      categoryId: 'other',
      note: text,
      confidence: 1.0,
      isQuery: true,
      queryType: queryType,
      queryTarget: queryTarget,
      timePeriod: timePeriod,
    );
  }

  final amountRegex = RegExp(
    r'(?:\d{1,3}(?:[.,]\d{3})*(?:[.,]\d+)?|\d+(?:[.,]\d+)?)',
  );
  final match = amountRegex.firstMatch(lower);
  double amount = 0;

  if (match != null) {
    final s = match.group(0)!;
    final commas = ','.allMatches(s).length;
    final dots = '.'.allMatches(s).length;

    if (commas > 0 && dots > 0) {
      final lastComma = s.lastIndexOf(',');
      final lastDot = s.lastIndexOf('.');
      if (lastDot > lastComma) {
        amount = double.tryParse(s.replaceAll(',', '')) ?? 0;
      } else {
        amount =
            double.tryParse(s.replaceAll('.', '').replaceAll(',', '.')) ?? 0;
      }
    } else if (commas > 0) {
      final parts = s.split(',');
      final lastPart = parts.last;
      if (commas > 1 || lastPart.length == 3) {
        amount = double.tryParse(s.replaceAll(',', '')) ?? 0;
      } else {
        amount = double.tryParse(s.replaceAll(',', '.')) ?? 0;
      }
    } else if (dots > 0) {
      if (dots > 1) {
        amount = double.tryParse(s.replaceAll('.', '')) ?? 0;
      } else {
        amount = double.tryParse(s) ?? 0;
      }
    } else {
      amount = double.tryParse(s) ?? 0;
    }
  }

  var type = TransactionType.expense;
  if (RegExp(r'(earned|income|salary|received|sold|deposit)').hasMatch(lower)) {
    type = TransactionType.income;
  }

  var categoryId = 'other';
  if (type == TransactionType.income) {
    if (lower.contains('salary') || lower.contains('wage')) {
      categoryId = 'salary';
    } else if (lower.contains('gift') || lower.contains('received')) {
      categoryId = 'gift';
    } else if (lower.contains('invest')) {
      categoryId = 'investment';
    }
  } else {
    for (final entry in _categoryKeywords.entries) {
      if (entry.value.any((k) => lower.contains(k))) {
        categoryId = entry.key;
        break;
      }
    }
  }

  final note =
      text.isEmpty ? '' : text[0].toUpperCase() + text.substring(1);

  return SmartParseResult(
    amount: amount,
    type: type,
    categoryId: categoryId,
    note: note,
    confidence: amount > 0 ? 0.8 : 0.0,
    isQuery: false,
  );
}
