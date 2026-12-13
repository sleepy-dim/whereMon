import '../models/types.dart';

class SmartParseResult {
  final double amount;
  final TransactionType type;
  final String categoryId;
  final String note;
  final double confidence;
  final bool isQuery;
  final bool isBudgetUpdate;
  final String? queryType;
  final String? queryTarget;
  final String? timePeriod;

  const SmartParseResult({
    required this.amount,
    required this.type,
    required this.categoryId,
    required this.note,
    required this.confidence,
    required this.isQuery,
    this.isBudgetUpdate = false,
    this.queryType,
    this.queryTarget,
    this.timePeriod,
  });
}

const Map<String, List<String>> _categoryKeywords = {
  'food': [
    'food',
    'lunch',
    'dinner',
    'breakfast',
    'meal',
    'restaurant',
    'groceries',
    'snack',
    'coffee',
    'cafe',
    'drink',
    'burger',
    'pizza',
  ],
  'transportation': [
    'transport',
    'taxi',
    'uber',
    'bus',
    'train',
    'ticket',
    'parking',
    'flight',
  ],
  'car': ['gas', 'fuel', 'petrol'],
  'shopping': [
    'shopping',
    'bought',
    'buy',
    'purchase',
    'clothes',
    'shoes',
    'amazon',
    'mall',
  ],
  'entertainment': [
    'movie',
    'cinema',
    'game',
    'fun',
    'party',
    'netflix',
    'subscription',
    'spotify',
  ],
  'home': [
    'bill',
    'electric',
    'water',
    'internet',
    'wifi',
    'house',
    'cleaning',
  ],
  'housing': ['rent', 'mortgage', 'apartment'],
  'health': [
    'doctor',
    'medicine',
    'pill',
    'hospital',
    'clinic',
    'gym',
    'sport',
    'fitness',
  ],
  'education': ['book', 'course', 'class', 'school', 'tuition'],
  'salary': ['salary', 'wage', 'paycheck'],
  'gifts': ['gift', 'present'],
  'gift': ['gift', 'present', 'donation'],
  'investment': ['investment', 'dividend'],
};

bool _containsPhrase(String text, String phrase) {
  final normalized = phrase.trim().toLowerCase();
  if (normalized.isEmpty) return false;
  return RegExp(r'(^|[^a-z0-9])' + RegExp.escape(normalized) + r'([^a-z0-9]|$)')
      .hasMatch(text);
}

String? _findCategoryId(
  String text, {
  List<Category> categories = const [],
  TransactionType? type,
}) {
  for (final category in categories) {
    if ((type == null || category.type == type) &&
        _containsPhrase(text, category.name)) {
      return category.id;
    }
  }

  for (final entry in _categoryKeywords.entries) {
    if (!entry.value.any((keyword) => _containsPhrase(text, keyword))) {
      continue;
    }
    if (categories.isEmpty) return entry.key;

    final category = categories.where((item) {
      return item.id == entry.key && (type == null || item.type == type);
    }).firstOrNull;
    if (category != null) return category.id;
  }
  return null;
}

double _parseAmount(String text) {
  final amountRegex = RegExp(
    r'(?:\d{1,3}(?:[.,]\d{3})*(?:[.,]\d+)?|\d+(?:[.,]\d+)?)',
  );
  final match = amountRegex.firstMatch(text);
  if (match == null) return 0;

  final value = match.group(0)!;
  final commas = ','.allMatches(value).length;
  final dots = '.'.allMatches(value).length;

  if (commas > 0 && dots > 0) {
    final lastComma = value.lastIndexOf(',');
    final lastDot = value.lastIndexOf('.');
    return lastDot > lastComma
        ? double.tryParse(value.replaceAll(',', '')) ?? 0
        : double.tryParse(value.replaceAll('.', '').replaceAll(',', '.')) ?? 0;
  }
  if (commas > 0) {
    final lastPart = value.split(',').last;
    return commas > 1 || lastPart.length == 3
        ? double.tryParse(value.replaceAll(',', '')) ?? 0
        : double.tryParse(value.replaceAll(',', '.')) ?? 0;
  }
  if (dots > 1) {
    return double.tryParse(value.replaceAll('.', '')) ?? 0;
  }
  return double.tryParse(value) ?? 0;
}

SmartParseResult parseSmartInput(
  String text, {
  List<Category> categories = const [],
}) {
  final lower = text.toLowerCase().trim();
  final amount = _parseAmount(lower);
  final hasBudgetSubject =
      lower.contains('budget') ||
      lower.contains('spending limit') ||
      lower.contains('spending cap') ||
      (lower.contains('spending') &&
          RegExp(r'\b(set|create|change|update|adjust)\b').hasMatch(lower));
  final isBudgetCommand =
      hasBudgetSubject &&
      RegExp(r'\b(set|create|change|update|adjust)\b').hasMatch(lower);

  if (isBudgetCommand) {
    return SmartParseResult(
      amount: amount,
      type: TransactionType.expense,
      categoryId:
          _findCategoryId(
            lower,
            categories: categories,
            type: TransactionType.expense,
          ) ??
          '',
      note: text,
      confidence: amount > 0 ? 0.95 : 0.4,
      isQuery: false,
      isBudgetUpdate: true,
    );
  }

  const queryPhrases = [
    'how much',
    'what is',
    'what did',
    'what have',
    'how did',
    'where did',
    'analyze',
    'analyse',
    'am i',
    'did i',
    'show me',
    'show my',
    'list my',
    'tell me',
    "what's",
    'whats',
  ];
  final looksLikeQuestion =
      queryPhrases.any((phrase) => lower.startsWith(phrase)) ||
      lower.endsWith('?');
  final asksAboutSpending =
      RegExp(r'\b(spent|spend|spending|expenses?|cost)\b').hasMatch(lower) ||
      lower.contains('money on') ||
      lower.contains('money go');
  final asksAboutBudget =
      lower.contains('budget') ||
      lower.contains('on track') ||
      lower.contains('spending limit');
  final isQuery =
      looksLikeQuestion ||
      lower.contains('on track') ||
      (asksAboutSpending && amount == 0);

  if (isQuery) {
    String? queryType;
    String? queryTarget;
    var timePeriod = 'month';

    if (lower.contains('balance') ||
        lower.contains('total money') ||
        lower.contains('left in my account')) {
      queryType = 'balance';
    } else if (asksAboutBudget) {
      queryType = 'budget_status';
      queryTarget = _findCategoryId(
        lower,
        categories: categories,
        type: TransactionType.expense,
      );
    } else if (asksAboutSpending) {
      queryTarget = _findCategoryId(
        lower,
        categories: categories,
        type: TransactionType.expense,
      );
      if (queryTarget != null) {
        queryType = 'spend_category';
      } else if (lower.startsWith('what did') ||
          lower.startsWith('what have') ||
          lower.startsWith('how did') ||
          lower.contains('money on') ||
          lower.contains('money go') ||
          lower.contains('where did') ||
          lower.contains('breakdown') ||
          lower.contains('analyze') ||
          lower.contains('analyse') ||
          lower.contains('by category')) {
        queryType = 'spend_breakdown';
      } else {
        queryType = 'spend_total';
      }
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
      confidence: 1,
      isQuery: true,
      queryType: queryType,
      queryTarget: queryTarget,
      timePeriod: timePeriod,
    );
  }

  final type =
      RegExp(r'\b(earned|income|salary|received|sold|deposit)\b')
          .hasMatch(lower)
      ? TransactionType.income
      : TransactionType.expense;
  var categoryId =
      _findCategoryId(lower, categories: categories, type: type) ?? 'other';

  if (type == TransactionType.income) {
    if (lower.contains('invest')) {
      categoryId = 'investment';
    } else if (lower.contains('salary') || lower.contains('wage')) {
      categoryId = 'salary';
    } else if (lower.contains('gift') || lower.contains('received')) {
      categoryId = 'gift';
    }
  }

  final note = text.isEmpty ? '' : text[0].toUpperCase() + text.substring(1);
  return SmartParseResult(
    amount: amount,
    type: type,
    categoryId: categoryId,
    note: note,
    confidence: amount > 0 ? 0.8 : 0,
    isQuery: false,
  );
}
