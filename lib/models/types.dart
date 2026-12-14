// Currency enum names intentionally use ISO 4217 uppercase codes.
// ignore_for_file: constant_identifier_names

enum TransactionType { expense, income, transfer }

enum RecurrenceFrequency { daily, weekly, monthly, yearly }

enum CurrencyCode { USD, EUR, GBP, JPY, INR, PKR, SAR, AED, CAD, AUD }

enum TabView { records, charts, assets, me }

enum ReportPeriod { week, month, year }

enum AssetType { crypto, gold, stock, realEstate, cash, other }

extension AssetTypeExt on AssetType {
  String get wireValue {
    switch (this) {
      case AssetType.realEstate:
        return 'real_estate';
      default:
        return name;
    }
  }

  static AssetType fromWire(String? value) {
    switch (value) {
      case 'crypto':
        return AssetType.crypto;
      case 'gold':
        return AssetType.gold;
      case 'stock':
        return AssetType.stock;
      case 'real_estate':
      case 'realEstate':
        return AssetType.realEstate;
      case 'cash':
        return AssetType.cash;
      default:
        return AssetType.other;
    }
  }
}

CurrencyCode currencyFromString(String? value) {
  return CurrencyCode.values.firstWhere(
    (c) => c.name == value,
    orElse: () => CurrencyCode.USD,
  );
}

TransactionType transactionTypeFromString(String? value) {
  return TransactionType.values.firstWhere(
    (t) => t.name == value,
    orElse: () => TransactionType.expense,
  );
}

RecurrenceFrequency recurrenceFromString(String? value) {
  return RecurrenceFrequency.values.firstWhere(
    (r) => r.name == value,
    orElse: () => RecurrenceFrequency.monthly,
  );
}

class RecurringProfile {
  final String id;
  final RecurrenceFrequency frequency;
  final String lastGenerated;
  final String nextDueDate;
  final double amount;
  final TransactionType type;
  final String categoryId;
  final String note;
  final List<int> reminderDays;

  const RecurringProfile({
    required this.id,
    required this.frequency,
    required this.lastGenerated,
    required this.nextDueDate,
    required this.amount,
    required this.type,
    required this.categoryId,
    required this.note,
    this.reminderDays = const [],
  });

  RecurringProfile copyWith({
    String? id,
    RecurrenceFrequency? frequency,
    String? lastGenerated,
    String? nextDueDate,
    double? amount,
    TransactionType? type,
    String? categoryId,
    String? note,
    List<int>? reminderDays,
  }) {
    return RecurringProfile(
      id: id ?? this.id,
      frequency: frequency ?? this.frequency,
      lastGenerated: lastGenerated ?? this.lastGenerated,
      nextDueDate: nextDueDate ?? this.nextDueDate,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      categoryId: categoryId ?? this.categoryId,
      note: note ?? this.note,
      reminderDays: reminderDays ?? this.reminderDays,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'frequency': frequency.name,
    'lastGenerated': lastGenerated,
    'nextDueDate': nextDueDate,
    'amount': amount,
    'type': type.name,
    'categoryId': categoryId,
    'note': note,
    'reminderDays': reminderDays,
  };

  factory RecurringProfile.fromJson(Map<String, dynamic> json) {
    return RecurringProfile(
      id: json['id']?.toString() ?? '',
      frequency: recurrenceFromString(json['frequency']?.toString()),
      lastGenerated: json['lastGenerated']?.toString() ?? '',
      nextDueDate: json['nextDueDate']?.toString() ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      type: transactionTypeFromString(json['type']?.toString()),
      categoryId: json['categoryId']?.toString() ?? 'other',
      note: json['note']?.toString() ?? '',
      reminderDays:
          (json['reminderDays'] as List<dynamic>?)
              ?.map((e) => (e as num).toInt())
              .toList() ??
          const [],
    );
  }
}

class Category {
  final String id;
  final String name;
  final String icon;
  final TransactionType type;
  final String color;
  final bool enabled;
  final double? budget;

  const Category({
    required this.id,
    required this.name,
    required this.icon,
    required this.type,
    required this.color,
    this.enabled = true,
    this.budget,
  });

  Category copyWith({
    String? id,
    String? name,
    String? icon,
    TransactionType? type,
    String? color,
    bool? enabled,
    double? budget,
    bool clearBudget = false,
  }) {
    return Category(
      id: id ?? this.id,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      type: type ?? this.type,
      color: color ?? this.color,
      enabled: enabled ?? this.enabled,
      budget: clearBudget ? null : (budget ?? this.budget),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'icon': icon,
    'type': type.name,
    'color': color,
    'enabled': enabled,
    if (budget != null) 'budget': budget,
  };

  factory Category.fromJson(Map<String, dynamic> json) {
    return Category(
      id: json['id']?.toString() ?? 'other',
      name: json['name']?.toString() ?? 'Other',
      icon: json['icon']?.toString() ?? 'MoreHorizontal',
      type: transactionTypeFromString(json['type']?.toString()),
      color: json['color']?.toString() ?? '#6b7280',
      enabled: json['enabled'] as bool? ?? true,
      budget: (json['budget'] as num?)?.toDouble(),
    );
  }
}

class Transaction {
  final String id;
  final double amount;
  final TransactionType type;
  final String categoryId;
  final String date; // YYYY-MM-DD
  final String note;
  final String? recurringId;
  final String? receiptUri;
  final String? walletId;
  final String? transferWalletId;
  final CurrencyCode? originalCurrency;
  final double? originalAmount;
  final double? exchangeRate;

  const Transaction({
    required this.id,
    required this.amount,
    required this.type,
    required this.categoryId,
    required this.date,
    this.note = '',
    this.recurringId,
    this.receiptUri,
    this.walletId,
    this.transferWalletId,
    this.originalCurrency,
    this.originalAmount,
    this.exchangeRate,
  });

  Transaction copyWith({
    String? id,
    double? amount,
    TransactionType? type,
    String? categoryId,
    String? date,
    String? note,
    String? recurringId,
    String? receiptUri,
    String? walletId,
    String? transferWalletId,
    CurrencyCode? originalCurrency,
    double? originalAmount,
    double? exchangeRate,
  }) {
    return Transaction(
      id: id ?? this.id,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      categoryId: categoryId ?? this.categoryId,
      date: date ?? this.date,
      note: note ?? this.note,
      recurringId: recurringId ?? this.recurringId,
      receiptUri: receiptUri ?? this.receiptUri,
      walletId: walletId ?? this.walletId,
      transferWalletId: transferWalletId ?? this.transferWalletId,
      originalCurrency: originalCurrency ?? this.originalCurrency,
      originalAmount: originalAmount ?? this.originalAmount,
      exchangeRate: exchangeRate ?? this.exchangeRate,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'amount': amount,
    'type': type.name,
    'categoryId': categoryId,
    'date': date,
    'note': note,
    if (recurringId != null) 'recurringId': recurringId,
    if (receiptUri != null) 'receiptUri': receiptUri,
    if (walletId != null) 'walletId': walletId,
    if (transferWalletId != null) 'transferWalletId': transferWalletId,
    if (originalCurrency != null) 'originalCurrency': originalCurrency!.name,
    if (originalAmount != null) 'originalAmount': originalAmount,
    if (exchangeRate != null) 'exchangeRate': exchangeRate,
  };

  factory Transaction.fromJson(Map<String, dynamic> json) {
    return Transaction(
      id: json['id']?.toString() ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      type: transactionTypeFromString(json['type']?.toString()),
      categoryId: json['categoryId']?.toString() ?? 'other',
      date: json['date']?.toString() ?? '',
      note: json['note']?.toString() ?? '',
      recurringId: json['recurringId']?.toString(),
      receiptUri: json['receiptUri']?.toString(),
      walletId: json['walletId']?.toString(),
      transferWalletId: json['transferWalletId']?.toString(),
      originalCurrency: json['originalCurrency'] != null
          ? currencyFromString(json['originalCurrency']?.toString())
          : null,
      originalAmount: (json['originalAmount'] as num?)?.toDouble(),
      exchangeRate: (json['exchangeRate'] as num?)?.toDouble(),
    );
  }
}

class DailyGroup {
  final String date;
  final List<Transaction> data;
  final double totalExpense;
  final double totalIncome;

  const DailyGroup({
    required this.date,
    required this.data,
    required this.totalExpense,
    required this.totalIncome,
  });
}

class SavingsGoal {
  final String id;
  final String name;
  final double targetAmount;
  final double currentAmount;
  final String color;
  final String icon;
  final String? targetDate;

  const SavingsGoal({
    required this.id,
    required this.name,
    required this.targetAmount,
    required this.currentAmount,
    this.color = '#4ecdc4',
    this.icon = 'Target',
    this.targetDate,
  });

  SavingsGoal copyWith({
    String? id,
    String? name,
    double? targetAmount,
    double? currentAmount,
    String? color,
    String? icon,
    String? targetDate,
  }) {
    return SavingsGoal(
      id: id ?? this.id,
      name: name ?? this.name,
      targetAmount: targetAmount ?? this.targetAmount,
      currentAmount: currentAmount ?? this.currentAmount,
      color: color ?? this.color,
      icon: icon ?? this.icon,
      targetDate: targetDate ?? this.targetDate,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'targetAmount': targetAmount,
    'currentAmount': currentAmount,
    'color': color,
    'icon': icon,
    if (targetDate != null) 'targetDate': targetDate,
  };

  factory SavingsGoal.fromJson(Map<String, dynamic> json) {
    return SavingsGoal(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      targetAmount: (json['targetAmount'] as num?)?.toDouble() ?? 0.0,
      currentAmount: (json['currentAmount'] as num?)?.toDouble() ?? 0.0,
      color: json['color']?.toString() ?? '#4ecdc4',
      icon: json['icon']?.toString() ?? 'Target',
      targetDate: json['targetDate']?.toString(),
    );
  }
}

class Debt {
  final String id;
  final String person;
  final double amount;
  final double paidAmount;
  final String type; // 'owes_me' | 'i_owe'
  final String? dueDate;
  final bool completed;
  final bool reminderEnabled;

  const Debt({
    required this.id,
    required this.person,
    required this.amount,
    this.paidAmount = 0,
    required this.type,
    this.dueDate,
    this.completed = false,
    this.reminderEnabled = true,
  });

  Debt copyWith({
    String? id,
    String? person,
    double? amount,
    double? paidAmount,
    String? type,
    String? dueDate,
    bool? completed,
    bool? reminderEnabled,
  }) {
    return Debt(
      id: id ?? this.id,
      person: person ?? this.person,
      amount: amount ?? this.amount,
      paidAmount: paidAmount ?? this.paidAmount,
      type: type ?? this.type,
      dueDate: dueDate ?? this.dueDate,
      completed: completed ?? this.completed,
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'person': person,
    'amount': amount,
    'paidAmount': paidAmount,
    'type': type,
    if (dueDate != null) 'dueDate': dueDate,
    'completed': completed,
    'reminderEnabled': reminderEnabled,
  };

  factory Debt.fromJson(Map<String, dynamic> json) {
    return Debt(
      id: json['id']?.toString() ?? '',
      person: json['person']?.toString() ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      paidAmount: (json['paidAmount'] as num?)?.toDouble() ?? 0.0,
      type: json['type']?.toString() ?? 'i_owe',
      dueDate: json['dueDate']?.toString(),
      completed: json['completed'] as bool? ?? false,
      reminderEnabled: json['reminderEnabled'] as bool? ?? true,
    );
  }
}

class NotificationItem {
  final String id;
  final String title;
  final double amount;
  final String date;
  final String type; // 'debt' | 'alert' | 'success'
  final bool isRead;
  final String? referenceId;

  const NotificationItem({
    required this.id,
    required this.title,
    required this.amount,
    required this.date,
    required this.type,
    this.isRead = false,
    this.referenceId,
  });

  NotificationItem copyWith({
    String? id,
    String? title,
    double? amount,
    String? date,
    String? type,
    bool? isRead,
    String? referenceId,
  }) {
    return NotificationItem(
      id: id ?? this.id,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      date: date ?? this.date,
      type: type ?? this.type,
      isRead: isRead ?? this.isRead,
      referenceId: referenceId ?? this.referenceId,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'amount': amount,
    'date': date,
    'type': type,
    'isRead': isRead,
    if (referenceId != null) 'referenceId': referenceId,
  };

  factory NotificationItem.fromJson(Map<String, dynamic> json) {
    return NotificationItem(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      date: json['date']?.toString() ?? '',
      type: json['type']?.toString() ?? 'alert',
      isRead: json['isRead'] as bool? ?? false,
      referenceId: json['referenceId']?.toString(),
    );
  }
}

class Asset {
  final String id;
  final String name;
  final double amount;
  final AssetType type;
  final String? note;
  final String? currency;
  final String lastUpdated;

  const Asset({
    required this.id,
    required this.name,
    required this.amount,
    required this.type,
    this.note,
    this.currency,
    required this.lastUpdated,
  });

  Asset copyWith({
    String? id,
    String? name,
    double? amount,
    AssetType? type,
    String? note,
    String? currency,
    String? lastUpdated,
  }) {
    return Asset(
      id: id ?? this.id,
      name: name ?? this.name,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      note: note ?? this.note,
      currency: currency ?? this.currency,
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'amount': amount,
    'type': type.wireValue,
    if (note != null) 'note': note,
    if (currency != null) 'currency': currency,
    'lastUpdated': lastUpdated,
  };

  factory Asset.fromJson(Map<String, dynamic> json) {
    return Asset(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      type: AssetTypeExt.fromWire(json['type']?.toString()),
      note: json['note']?.toString(),
      currency: json['currency']?.toString(),
      lastUpdated: json['lastUpdated']?.toString() ?? '',
    );
  }
}

class Wallet {
  final String id;
  final String name;
  final String icon;
  final String color;
  final double balance;
  final bool excludeFromTotal;

  const Wallet({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    this.balance = 0,
    this.excludeFromTotal = false,
  });

  Wallet copyWith({
    String? id,
    String? name,
    String? icon,
    String? color,
    double? balance,
    bool? excludeFromTotal,
  }) {
    return Wallet(
      id: id ?? this.id,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      color: color ?? this.color,
      balance: balance ?? this.balance,
      excludeFromTotal: excludeFromTotal ?? this.excludeFromTotal,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'icon': icon,
    'color': color,
    'balance': balance,
    'excludeFromTotal': excludeFromTotal,
  };

  factory Wallet.fromJson(Map<String, dynamic> json) {
    return Wallet(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      icon: json['icon']?.toString() ?? 'Wallet',
      color: json['color']?.toString() ?? '#ffd700',
      balance: (json['balance'] as num?)?.toDouble() ?? 0.0,
      excludeFromTotal: json['excludeFromTotal'] as bool? ?? false,
    );
  }
}

class AppSettings {
  final CurrencyCode currency;
  final bool enableQuickAddNotification;
  final bool enablePersistentNotification;
  final bool enableDebtReminders;
  final bool quickAddIncludeIncome;
  final String theme; // 'dark' | 'light'
  final bool enableAssetBalance;
  final bool enableWallets;
  final bool enableSystemNotifications;
  final List<int> widgetShortcuts;
  final List<int> budgetAlertThresholds;
  final String? defaultExpenseCategoryId;
  final String? defaultIncomeCategoryId;
  final bool showSearchBar;
  final bool hasSeenOnboarding;
  final bool enableGroqAssistant;

  const AppSettings({
    this.currency = CurrencyCode.USD,
    this.enableQuickAddNotification = false,
    this.enablePersistentNotification = false,
    this.enableDebtReminders = true,
    this.quickAddIncludeIncome = false,
    this.theme = 'dark',
    this.enableAssetBalance = false,
    this.enableWallets = false,
    this.enableSystemNotifications = true,
    this.widgetShortcuts = const [10, 50, 100],
    this.budgetAlertThresholds = const [50, 75, 90],
    this.defaultExpenseCategoryId,
    this.defaultIncomeCategoryId,
    this.showSearchBar = true,
    this.hasSeenOnboarding = false,
    this.enableGroqAssistant = false,
  });

  AppSettings copyWith({
    CurrencyCode? currency,
    bool? enableQuickAddNotification,
    bool? enablePersistentNotification,
    bool? enableDebtReminders,
    bool? quickAddIncludeIncome,
    String? theme,
    bool? enableAssetBalance,
    bool? enableWallets,
    bool? enableSystemNotifications,
    List<int>? widgetShortcuts,
    List<int>? budgetAlertThresholds,
    String? defaultExpenseCategoryId,
    String? defaultIncomeCategoryId,
    bool? showSearchBar,
    bool? hasSeenOnboarding,
    bool? enableGroqAssistant,
  }) {
    return AppSettings(
      currency: currency ?? this.currency,
      enableQuickAddNotification:
          enableQuickAddNotification ?? this.enableQuickAddNotification,
      enablePersistentNotification:
          enablePersistentNotification ?? this.enablePersistentNotification,
      enableDebtReminders: enableDebtReminders ?? this.enableDebtReminders,
      quickAddIncludeIncome:
          quickAddIncludeIncome ?? this.quickAddIncludeIncome,
      theme: theme ?? this.theme,
      enableAssetBalance: enableAssetBalance ?? this.enableAssetBalance,
      enableWallets: enableWallets ?? this.enableWallets,
      enableSystemNotifications:
          enableSystemNotifications ?? this.enableSystemNotifications,
      widgetShortcuts: widgetShortcuts ?? this.widgetShortcuts,
      budgetAlertThresholds:
          budgetAlertThresholds ?? this.budgetAlertThresholds,
      defaultExpenseCategoryId:
          defaultExpenseCategoryId ?? this.defaultExpenseCategoryId,
      defaultIncomeCategoryId:
          defaultIncomeCategoryId ?? this.defaultIncomeCategoryId,
      showSearchBar: showSearchBar ?? this.showSearchBar,
      hasSeenOnboarding: hasSeenOnboarding ?? this.hasSeenOnboarding,
      enableGroqAssistant:
          enableGroqAssistant ?? this.enableGroqAssistant,
    );
  }

  Map<String, dynamic> toJson() => {
    'currency': currency.name,
    'enableQuickAddNotification': enableQuickAddNotification,
    'enablePersistentNotification': enablePersistentNotification,
    'enableDebtReminders': enableDebtReminders,
    'quickAddIncludeIncome': quickAddIncludeIncome,
    'theme': theme,
    'enableAssetBalance': enableAssetBalance,
    'enableWallets': enableWallets,
    'enableSystemNotifications': enableSystemNotifications,
    'widgetShortcuts': widgetShortcuts,
    'budgetAlertThresholds': budgetAlertThresholds,
    if (defaultExpenseCategoryId != null)
      'defaultExpenseCategoryId': defaultExpenseCategoryId,
    if (defaultIncomeCategoryId != null)
      'defaultIncomeCategoryId': defaultIncomeCategoryId,
    'showSearchBar': showSearchBar,
    'hasSeenOnboarding': hasSeenOnboarding,
    'enableGroqAssistant': enableGroqAssistant,
  };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings(
      currency: currencyFromString(json['currency']?.toString()),
      enableQuickAddNotification:
          json['enableQuickAddNotification'] as bool? ?? false,
      enablePersistentNotification:
          json['enablePersistentNotification'] as bool? ?? false,
      enableDebtReminders: json['enableDebtReminders'] as bool? ?? true,
      quickAddIncludeIncome: json['quickAddIncludeIncome'] as bool? ?? false,
      theme: json['theme']?.toString() ?? 'dark',
      enableAssetBalance: json['enableAssetBalance'] as bool? ?? false,
      enableWallets: json['enableWallets'] as bool? ?? false,
      enableSystemNotifications:
          json['enableSystemNotifications'] as bool? ?? true,
      widgetShortcuts:
          (json['widgetShortcuts'] as List<dynamic>?)
              ?.map((e) => (e as num).toInt())
              .toList() ??
          const [10, 50, 100],
      budgetAlertThresholds:
          (json['budgetAlertThresholds'] as List<dynamic>?)
              ?.map((e) => (e as num).toInt())
              .toList() ??
          const [50, 75, 90],
      defaultExpenseCategoryId: json['defaultExpenseCategoryId']?.toString(),
      defaultIncomeCategoryId: json['defaultIncomeCategoryId']?.toString(),
      showSearchBar: json['showSearchBar'] as bool? ?? true,
      hasSeenOnboarding: json['hasSeenOnboarding'] as bool? ?? false,
      enableGroqAssistant: json['enableGroqAssistant'] as bool? ?? false,
    );
  }
}
