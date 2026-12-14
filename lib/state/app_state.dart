import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/app_constants.dart';
import '../models/types.dart';
import '../services/firebase_services.dart';
import '../services/notification_service.dart';
import '../services/report_service.dart';
import '../services/smart_parser.dart';
import '../utils/formatters.dart';

class SmartMessage {
  final String text;
  final bool isUser;
  const SmartMessage({required this.text, required this.isUser});
}

class AppState extends ChangeNotifier {
  bool isLoading = true;
  TabView activeTab = TabView.records;

  List<Category> categories = List<Category>.from(initialCategories);
  List<Transaction> transactions = [];
  List<Asset> assets = [];
  List<Wallet> wallets = [];
  List<SavingsGoal> goals = [];
  List<Debt> debts = [];
  List<RecurringProfile> recurringProfiles = [];
  List<NotificationItem> notificationLog = [];
  AppSettings settings = const AppSettings();

  // Filter / View State
  String searchQuery = '';
  String historyFilter = 'month'; // 'month' | '7days' | '30days' | 'ytd'
  bool isCalendarOpen = false;
  DateTime calendarViewDate = DateTime.now();
  DateTime? selectedDate;
  DateTime homeFilterDate = DateTime.now();

  // Report State
  ReportPeriod reportPeriod = ReportPeriod.month;
  DateTime viewDate = DateTime.now();
  TransactionType reportType = TransactionType.expense;

  // Smart Input Chat State
  List<SmartMessage> smartMessages = [];
  SmartParseResult? pendingSmartData;

  // Toast Feedback
  String? toastMessage;
  bool showOnboarding = false;
  bool isCloudSyncing = false;
  String? cloudSyncError;

  SharedPreferences? _prefs;
  Future<void> _cloudWriteQueue = Future<void>.value();
  bool _suppressCloudSync = false;

  AppState() {
    _init();
  }

  Future<void> _init() async {
    _prefs = await SharedPreferences.getInstance();
    await _loadData();
    if (FirebaseBootstrap.isInitialized &&
        FirebaseAccountService.instance.currentUser != null) {
      try {
        await _syncCloudData();
      } catch (error, stackTrace) {
        debugPrint('Cloud sync failed during startup: $error\n$stackTrace');
        cloudSyncError =
            'Cloud sync failed. Your local data is still available.';
      }
    }
    await NotificationService.instance.init();
    await NotificationService.instance.requestPermissions();

    if (settings.enablePersistentNotification) {
      await NotificationService.instance.showPersistentNotification();
    }

    _processRecurringTransactions();
    _syncNotifications();
    await _checkBudgetAlerts();
    await _checkMonthlySummary();
    await _checkDebtsDueToday();
    await NotificationService.instance.scheduleExactDebtReminders(
      debts,
      settings,
    );
    await NotificationService.instance.scheduleExactSubscriptionReminders(
      recurringProfiles,
      settings,
    );

    isLoading = false;
    notifyListeners();
  }

  Future<void> _loadData() async {
    final prefs = _prefs;
    if (prefs == null) return;

    try {
      final rawCats = prefs.getString('categories');
      if (rawCats != null) {
        final decoded = (jsonDecode(rawCats) as List<dynamic>)
            .map((e) => Category.fromJson(e as Map<String, dynamic>))
            .toList();
        final initialIds = initialCategories.map((c) => c.id).toSet();
        final customRegex = RegExp(r'_[0-9]{4}$');
        final pruned = decoded
            .where(
              (c) => initialIds.contains(c.id) || customRegex.hasMatch(c.id),
            )
            .toList();
        final existingIds = pruned.map((c) => c.id).toSet();
        final missing = initialCategories.where(
          (c) => !existingIds.contains(c.id),
        );
        categories = [...pruned, ...missing];
      }

      transactions = _decodeList(
        prefs.getString('transactions'),
        Transaction.fromJson,
      );
      goals = _decodeList(prefs.getString('goals'), SavingsGoal.fromJson);
      debts = _decodeList(prefs.getString('debts'), Debt.fromJson);
      assets = _decodeList(prefs.getString('assets'), Asset.fromJson);
      wallets = _decodeList(prefs.getString('wallets'), Wallet.fromJson);
      recurringProfiles = _decodeList(
        prefs.getString('recurringProfiles'),
        RecurringProfile.fromJson,
      );
      notificationLog = _decodeList(
        prefs.getString('notificationLog'),
        NotificationItem.fromJson,
      );

      final rawSettings = prefs.getString('settings');
      if (rawSettings != null) {
        settings = AppSettings.fromJson(
          jsonDecode(rawSettings) as Map<String, dynamic>,
        );
        if (!settings.hasSeenOnboarding) {
          showOnboarding = true;
        }
      } else {
        showOnboarding = true;
      }
    } catch (e) {
      debugPrint('Failed to load data: $e');
    }
  }

  List<T> _decodeList<T>(
    String? raw,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    if (raw == null || raw.isEmpty) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list.map((e) => fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> _save(String key, dynamic value) async {
    final prefs = _prefs;
    if (prefs == null) return;
    final previousEncoded = prefs.getString(key);
    final encoded = jsonEncode(value);
    await prefs.setString(key, encoded);
    if (_suppressCloudSync ||
        !FirebaseBootstrap.isInitialized ||
        FirebaseAccountService.instance.currentUser == null ||
        !FirebaseDataService.collectionKeys.contains(key)) {
      return;
    }

    final stableValue = jsonDecode(encoded);
    final previousValue = previousEncoded == null
        ? null
        : jsonDecode(previousEncoded);
    dynamic cloudValue = stableValue;
    dynamic cloudPreviousValue = previousValue;
    if (key == 'settings') {
      if (stableValue is! Map<String, dynamic>) {
        throw const FormatException('Invalid settings data for cloud sync.');
      }
      cloudValue = _settingsWithoutDeviceAiConsent(stableValue);
      cloudPreviousValue = previousValue is Map<String, dynamic>
          ? _settingsWithoutDeviceAiConsent(previousValue)
          : null;
    }
    final pending = _cloudWriteQueue.then((_) {
      return FirebaseDataService.instance.writeCollection(
        key,
        cloudValue,
        previousValue: cloudPreviousValue,
      );
    });
    _cloudWriteQueue = pending.catchError((Object error, StackTrace stack) {
      debugPrint('Cloud sync failed: $error\n$stack');
      cloudSyncError =
          'Cloud sync failed. Your changes are saved on this device.';
      notifyListeners();
    });
    await _cloudWriteQueue;
  }

  Map<String, dynamic> _currentSnapshot({bool forCloud = false}) => {
    'categories': categories.map((item) => item.toJson()).toList(),
    'transactions': transactions.map((item) => item.toJson()).toList(),
    'goals': goals.map((item) => item.toJson()).toList(),
    'debts': debts.map((item) => item.toJson()).toList(),
    'assets': assets.map((item) => item.toJson()).toList(),
    'wallets': wallets.map((item) => item.toJson()).toList(),
    'recurringProfiles': recurringProfiles
        .map((item) => item.toJson())
        .toList(),
    'notificationLog': notificationLog.map((item) => item.toJson()).toList(),
    'settings': forCloud
        ? _settingsWithoutDeviceAiConsent(settings.toJson())
        : settings.toJson(),
  };

  Map<String, dynamic> _settingsWithoutDeviceAiConsent(
    Map<String, dynamic> value,
  ) {
    final cloudSettings = Map<String, dynamic>.from(value);
    cloudSettings.remove('enableGroqAssistant');
    return cloudSettings;
  }

  Future<void> _syncCloudData() async {
    isCloudSyncing = true;
    cloudSyncError = null;
    notifyListeners();
    try {
      await _cloudWriteQueue;
      final remoteSnapshot = await FirebaseDataService.instance.readSnapshot();
      if (remoteSnapshot == null) {
        await FirebaseDataService.instance.writeSnapshot(
          _currentSnapshot(forCloud: true),
        );
      } else {
        await _applyCloudSnapshot(remoteSnapshot);
      }
    } finally {
      isCloudSyncing = false;
      notifyListeners();
    }
  }

  Future<void> _applyCloudSnapshot(Map<String, dynamic> snapshot) async {
    _suppressCloudSync = true;
    try {
      categories = _decodeCloudList(snapshot['categories'], Category.fromJson);
      transactions = _decodeCloudList(
        snapshot['transactions'],
        Transaction.fromJson,
      );
      goals = _decodeCloudList(snapshot['goals'], SavingsGoal.fromJson);
      debts = _decodeCloudList(snapshot['debts'], Debt.fromJson);
      assets = _decodeCloudList(snapshot['assets'], Asset.fromJson);
      wallets = _decodeCloudList(snapshot['wallets'], Wallet.fromJson);
      recurringProfiles = _decodeCloudList(
        snapshot['recurringProfiles'],
        RecurringProfile.fromJson,
      );
      notificationLog = _decodeCloudList(
        snapshot['notificationLog'],
        NotificationItem.fromJson,
      );
      final remoteSettings = snapshot['settings'];
      if (remoteSettings is Map<String, dynamic>) {
        settings = AppSettings.fromJson(remoteSettings)
            .copyWith(enableGroqAssistant: settings.enableGroqAssistant);
      }
      await _persistSnapshotLocally();
    } finally {
      _suppressCloudSync = false;
    }
  }

  List<T> _decodeCloudList<T>(
    dynamic value,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    if (value is! List) {
      throw const FormatException('Invalid cloud data collection.');
    }
    return value.map((item) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException('Invalid record in cloud data collection.');
      }
      return fromJson(item);
    }).toList();
  }

  Future<void> _persistSnapshotLocally() async {
    final prefs = _prefs;
    if (prefs == null) return;
    final snapshot = _currentSnapshot();
    for (final entry in snapshot.entries) {
      await prefs.setString(entry.key, jsonEncode(entry.value));
    }
  }

  Future<void> connectGoogleAccount() async {
    if (!FirebaseBootstrap.isInitialized) {
      throw StateError(
        'Set up Firebase using the project instructions in README.md first.',
      );
    }
    isCloudSyncing = true;
    cloudSyncError = null;
    notifyListeners();
    try {
      await FirebaseAccountService.instance.signInWithGoogle();
      await _syncCloudData();
    } catch (error) {
      cloudSyncError = error.toString();
      rethrow;
    } finally {
      isCloudSyncing = false;
      notifyListeners();
    }
  }

  Future<void> disconnectGoogleAccount() async {
    await FirebaseAccountService.instance.signOut();
    cloudSyncError = null;
    notifyListeners();
  }

  String? get signedInEmail =>
      FirebaseAccountService.instance.currentUser?.email;

  void _saveAll() {
    _save('categories', categories.map((e) => e.toJson()).toList());
    _save('transactions', transactions.map((e) => e.toJson()).toList());
    _save('goals', goals.map((e) => e.toJson()).toList());
    _save('debts', debts.map((e) => e.toJson()).toList());
    _save('assets', assets.map((e) => e.toJson()).toList());
    _save('wallets', wallets.map((e) => e.toJson()).toList());
    _save(
      'recurringProfiles',
      recurringProfiles.map((e) => e.toJson()).toList(),
    );
    _save('notificationLog', notificationLog.map((e) => e.toJson()).toList());
    _save('settings', settings.toJson());
  }

  void showToast(String msg) {
    toastMessage = msg;
    notifyListeners();
    Future.delayed(const Duration(seconds: 4), () {
      if (toastMessage == msg) {
        toastMessage = null;
        notifyListeners();
      }
    });
  }

  void setActiveTab(TabView tab) {
    activeTab = tab;
    notifyListeners();
  }

  void setSearchQuery(String q) {
    searchQuery = q;
    notifyListeners();
  }

  void setHistoryFilter(String filter) {
    historyFilter = filter;
    notifyListeners();
  }

  void toggleCalendar() {
    isCalendarOpen = !isCalendarOpen;
    notifyListeners();
  }

  void setCalendarViewDate(DateTime d) {
    calendarViewDate = d;
    notifyListeners();
  }

  void setSelectedDate(DateTime? d) {
    selectedDate = d;
    notifyListeners();
  }

  void setHomeFilterDate(DateTime d) {
    homeFilterDate = d;
    notifyListeners();
  }

  void setReportPeriod(ReportPeriod p) {
    reportPeriod = p;
    notifyListeners();
  }

  void setViewDate(DateTime d) {
    viewDate = d;
    notifyListeners();
  }

  void setReportType(TransactionType t) {
    reportType = t;
    notifyListeners();
  }

  void finishOnboarding() {
    showOnboarding = false;
    settings = settings.copyWith(hasSeenOnboarding: true);
    _save('settings', settings.toJson());
    notifyListeners();
  }

  void openOnboarding() {
    showOnboarding = true;
    notifyListeners();
  }

  void updateSettings(AppSettings updated) {
    final prevPersistent = settings.enablePersistentNotification;
    settings = updated;
    _save('settings', settings.toJson());

    if (updated.enablePersistentNotification != prevPersistent) {
      if (updated.enablePersistentNotification) {
        NotificationService.instance.showPersistentNotification();
      } else {
        NotificationService.instance.cancelPersistentNotification();
      }
    }

    NotificationService.instance.scheduleExactDebtReminders(debts, settings);
    NotificationService.instance.scheduleExactSubscriptionReminders(
      recurringProfiles,
      settings,
    );
    notifyListeners();
  }

  Future<void> resetData() async {
    transactions = [];
    goals = [];
    debts = [];
    notificationLog = [];
    categories = List<Category>.from(initialCategories);
    recurringProfiles = [];
    _saveAll();
    await NotificationService.instance.cancelAllScheduledReminders();
    await NotificationService.instance.cancelPersistentNotification();
    notifyListeners();
  }

  // --- Computed Properties ---
  List<Wallet> get computedWallets {
    return wallets.map((w) {
      double bal = 0;
      for (final t in transactions) {
        if (t.walletId == w.id) {
          if (t.type == TransactionType.income) {
            bal += t.amount;
          } else {
            bal -= t.amount;
          }
        }
        if (t.type == TransactionType.transfer && t.transferWalletId == w.id) {
          bal += t.amount;
        }
      }
      return w.copyWith(balance: bal);
    }).toList();
  }

  List<Transaction> get baseTransactions {
    if (!settings.enableWallets) return transactions;
    final excluded = wallets
        .where((w) => w.excludeFromTotal)
        .map((w) => w.id)
        .toSet();
    return transactions
        .where((t) => t.walletId == null || !excluded.contains(t.walletId))
        .toList();
  }

  List<Transaction> get displayedTransactions {
    List<Transaction> list;
    if (selectedDate != null) {
      final selStr = formatDateForInput(selectedDate!);
      list = baseTransactions.where((t) => t.date == selStr).toList();
    } else {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      list = baseTransactions.where((t) {
        final tDate = parseLocalDate(t.date);
        if (historyFilter == '7days') {
          final past = today.subtract(const Duration(days: 7));
          return !tDate.isBefore(past) && !tDate.isAfter(today);
        } else if (historyFilter == '30days') {
          final past = today.subtract(const Duration(days: 30));
          return !tDate.isBefore(past) && !tDate.isAfter(today);
        } else if (historyFilter == 'ytd') {
          return tDate.year == today.year && !tDate.isAfter(today);
        } else {
          return tDate.month == homeFilterDate.month &&
              tDate.year == homeFilterDate.year;
        }
      }).toList();
    }

    if (searchQuery.trim().isNotEmpty) {
      final lower = searchQuery.toLowerCase();
      list = list.where((t) {
        final catName =
            categories
                .where((c) => c.id == t.categoryId)
                .firstOrNull
                ?.name
                .toLowerCase() ??
            '';
        return t.note.toLowerCase().contains(lower) ||
            catName.contains(lower) ||
            t.amount.toString().contains(lower);
      }).toList();
    }
    return list;
  }

  List<DailyGroup> get groupedTransactions =>
      groupTransactionsByDate(displayedTransactions);

  double get totalIncome => displayedTransactions
      .where((t) => t.type == TransactionType.income)
      .fold(0.0, (s, t) => s + t.amount);

  double get totalExpense => displayedTransactions
      .where((t) => t.type == TransactionType.expense)
      .fold(0.0, (s, t) => s + t.amount);

  double get assetTotal => settings.enableAssetBalance
      ? assets.fold(0.0, (s, a) => s + a.amount)
      : 0.0;

  double get balance {
    final double walletsTotal;
    if (settings.enableWallets) {
      final generalBalance = transactions.where((t) => t.walletId == null).fold(
        0.0,
        (sum, t) {
          if (t.type == TransactionType.income) return sum + t.amount;
          if (t.type == TransactionType.expense) return sum - t.amount;
          return sum;
        },
      );
      walletsTotal =
          computedWallets
              .where((w) => !w.excludeFromTotal)
              .fold(0.0, (sum, w) => sum + w.balance) +
          generalBalance;
    } else {
      final inc = transactions
          .where((t) => t.type == TransactionType.income)
          .fold(0.0, (s, t) => s + t.amount);
      final exp = transactions
          .where((t) => t.type == TransactionType.expense)
          .fold(0.0, (s, t) => s + t.amount);
      walletsTotal = inc - exp;
    }
    return walletsTotal + assetTotal;
  }

  List<Transaction> get filteredReportData {
    return baseTransactions.where((t) {
      final tDate = parseLocalDate(t.date);
      if (reportPeriod == ReportPeriod.year) {
        return tDate.year == viewDate.year;
      } else if (reportPeriod == ReportPeriod.month) {
        return tDate.year == viewDate.year && tDate.month == viewDate.month;
      } else {
        final start = getStartOfWeek(viewDate);
        final end = getEndOfWeek(viewDate);
        return !tDate.isBefore(start) && !tDate.isAfter(end);
      }
    }).toList();
  }

  // --- Notifications ---
  void addNotification(
    String title,
    double amount,
    String type, {
    String? referenceId,
  }) {
    final today = formatDateForInput(DateTime.now());
    if (referenceId != null) {
      final idx = notificationLog.indexWhere(
        (n) => n.referenceId == referenceId,
      );
      if (idx != -1) {
        final existing = notificationLog[idx];
        if (existing.date == today &&
            existing.amount == amount &&
            existing.title == title) {
          return;
        }
        notificationLog[idx] = existing.copyWith(
          title: title,
          amount: amount,
          date: today,
        );
        _save(
          'notificationLog',
          notificationLog.map((e) => e.toJson()).toList(),
        );
        return;
      }
    }

    final newNotif = NotificationItem(
      id: '${DateTime.now().millisecondsSinceEpoch}${Random().nextInt(9999)}',
      title: title,
      amount: amount,
      date: today,
      type: type,
      isRead: false,
      referenceId: referenceId,
    );
    notificationLog = [newNotif, ...notificationLog];
    _save('notificationLog', notificationLog.map((e) => e.toJson()).toList());
  }

  void markNotificationAsRead(String id) {
    notificationLog = notificationLog
        .map((n) => n.id == id ? n.copyWith(isRead: true) : n)
        .toList();
    _save('notificationLog', notificationLog.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void markAllNotificationsAsRead() {
    notificationLog = notificationLog
        .map((n) => n.copyWith(isRead: true))
        .toList();
    _save('notificationLog', notificationLog.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void clearNotificationHistory() {
    notificationLog = [];
    _save('notificationLog', []);
    notifyListeners();
  }

  void removeNotificationsByReference(String referenceId) {
    notificationLog = notificationLog
        .where((n) => n.referenceId != referenceId)
        .toList();
  }

  void _syncNotifications() {
    final now = DateTime.now();

    final monthExp = transactions
        .where((t) {
          final d = parseLocalDate(t.date);
          return t.type == TransactionType.expense &&
              d.month == now.month &&
              d.year == now.year;
        })
        .fold(0.0, (s, t) => s + t.amount);
    final monthInc = transactions
        .where((t) {
          final d = parseLocalDate(t.date);
          return t.type == TransactionType.income &&
              d.month == now.month &&
              d.year == now.year;
        })
        .fold(0.0, (s, t) => s + t.amount);

    final deficitId = 'deficit-${now.month}-${now.year}';
    if (monthExp > monthInc && monthInc > 0) {
      addNotification(
        'Spending Alert: Budget Deficit',
        monthExp - monthInc,
        'alert',
        referenceId: deficitId,
      );
    } else {
      removeNotificationsByReference(deficitId);
    }

    for (final c in categories) {
      final spent = transactions
          .where((t) {
            final d = parseLocalDate(t.date);
            return t.categoryId == c.id &&
                t.type == TransactionType.expense &&
                d.month == now.month &&
                d.year == now.year;
          })
          .fold(0.0, (s, t) => s + t.amount);
      final budgetId = 'budget-${c.id}-${now.month}-${now.year}';
      if (c.budget != null && c.budget! > 0 && spent > c.budget!) {
        addNotification(
          'Budget Exceeded: ${c.name}',
          spent - c.budget!,
          'alert',
          referenceId: budgetId,
        );
      } else {
        removeNotificationsByReference(budgetId);
      }
    }

    final today = DateTime(now.year, now.month, now.day);
    for (final d in debts) {
      final refId = 'debt-alert-${d.id}';
      if (d.dueDate != null && d.dueDate!.isNotEmpty && !d.completed) {
        final due = parseLocalDate(d.dueDate!);
        final diffDays = due.difference(today).inDays;
        if (diffDays <= 1) {
          final isOwesMe = d.type == 'owes_me';
          String title;
          if (diffDays == 0) {
            title = isOwesMe
                ? 'Collect from ${d.person} today'
                : 'Pay ${d.person} today';
          } else if (diffDays == 1) {
            title = isOwesMe
                ? 'Collect from ${d.person} tomorrow'
                : 'Pay ${d.person} tomorrow';
          } else {
            title = isOwesMe
                ? 'Overdue: ${d.person} (${diffDays.abs()}d)'
                : 'Overdue: Pay ${d.person} (${diffDays.abs()}d)';
          }
          addNotification(
            title,
            d.amount - d.paidAmount,
            'debt',
            referenceId: refId,
          );
        } else {
          removeNotificationsByReference(refId);
        }
      } else if (d.completed) {
        removeNotificationsByReference(refId);
      }
    }
  }

  Future<void> _checkBudgetAlerts() async {
    final prefs = _prefs;
    if (prefs == null) return;
    final now = DateTime.now();

    for (final c in categories.where(
      (c) => c.budget != null && c.budget! > 0,
    )) {
      final spent = transactions
          .where((t) {
            final d = parseLocalDate(t.date);
            return t.categoryId == c.id &&
                t.type == TransactionType.expense &&
                d.month == now.month &&
                d.year == now.year;
          })
          .fold(0.0, (s, t) => s + t.amount);
      final pct = (spent / c.budget!) * 100;

      if (spent > c.budget!) {
        final key = 'budget-alert-${c.id}-${formatDateForInput(now)}';
        if (!(prefs.getBool(key) ?? false)) {
          showToast('[Warning] Budget exceeded: ${c.name}');
          await prefs.setBool(key, true);
        }
      }

      if (settings.budgetAlertThresholds.isNotEmpty) {
        final sorted = [...settings.budgetAlertThresholds]
          ..sort((a, b) => b.compareTo(a));
        final reached = sorted.where((t) => pct >= t && pct < 100).firstOrNull;
        if (reached != null) {
          final key = 'smart-budget-${c.id}-${now.year}-${now.month}-$reached';
          if (!(prefs.getBool(key) ?? false)) {
            showToast('[Warning] ${c.name}: ${pct.round()}% of budget used');
            await prefs.setBool(key, true);
          }
        }
      }
    }
  }

  Future<void> _checkMonthlySummary() async {
    final prefs = _prefs;
    if (prefs == null || transactions.isEmpty) return;

    final now = DateTime.now();
    final lastMonth = DateTime(now.year, now.month - 1, 1);
    final key = 'summary-sent-${lastMonth.year}-${lastMonth.month}';
    if (prefs.getBool(key) ?? false) return;

    final lmInc = transactions
        .where((t) {
          final d = parseLocalDate(t.date);
          return t.type == TransactionType.income &&
              d.month == lastMonth.month &&
              d.year == lastMonth.year;
        })
        .fold(0.0, (s, t) => s + t.amount);

    final lmExp = transactions
        .where((t) {
          final d = parseLocalDate(t.date);
          return t.type == TransactionType.expense &&
              d.month == lastMonth.month &&
              d.year == lastMonth.year;
        })
        .fold(0.0, (s, t) => s + t.amount);

    if (lmInc > lmExp) {
      final saved = lmInc - lmExp;
      final msg =
          'Congratulations! You saved ${formatCurrency(saved, settings.currency)} last month. Keep it up!';
      if (settings.enableSystemNotifications) {
        await NotificationService.instance.sendSystemNotification(
          'Monthly Savings',
          msg,
        );
      }
      addNotification('Saved last month', saved, 'success');
    }
    await prefs.setBool(key, true);
  }

  Future<void> _checkDebtsDueToday() async {
    final prefs = _prefs;
    if (prefs == null || debts.isEmpty) return;

    final todayStr = formatDateForInput(DateTime.now());
    final key = 'debt-checked-$todayStr';
    if (prefs.getBool(key) ?? false) return;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    for (final d in debts) {
      if (d.dueDate != null &&
          d.dueDate!.isNotEmpty &&
          !d.completed &&
          d.reminderEnabled) {
        final due = parseLocalDate(d.dueDate!);
        final diffDays = due.difference(today).inDays;
        if (diffDays <= 0 && settings.enableDebtReminders) {
          final isOwesMe = d.type == 'owes_me';
          final title = diffDays == 0
              ? (isOwesMe
                    ? 'Collect from ${d.person} today'
                    : 'Pay ${d.person} today')
              : (isOwesMe
                    ? 'Overdue: Collect from ${d.person}'
                    : 'Overdue: Pay ${d.person}');
          final body = isOwesMe
              ? '${d.person} owes you ${formatCurrency(d.amount, settings.currency)}${diffDays < 0 ? ' — ${diffDays.abs()} days overdue' : ''}'
              : 'You owe ${d.person} ${formatCurrency(d.amount, settings.currency)}${diffDays < 0 ? ' — ${diffDays.abs()} days overdue' : ''}';
          await NotificationService.instance.sendReminderNotification(
            title,
            body,
          );
        }
      }
    }
    await prefs.setBool(key, true);
  }

  void _processRecurringTransactions() {
    if (recurringProfiles.isEmpty) return;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final newTx = <Transaction>[];
    final updatedProfiles = <RecurringProfile>[];
    bool changed = false;

    for (var p in recurringProfiles) {
      var due = parseLocalDate(p.nextDueDate);
      while (!due.isAfter(today)) {
        final t = Transaction(
          id: '${DateTime.now().millisecondsSinceEpoch}${Random().nextInt(9999)}',
          amount: p.amount,
          type: p.type,
          categoryId: p.categoryId,
          date: formatDateForInput(due),
          note: '${p.note} (Recurring)',
          recurringId: p.id,
        );
        newTx.add(t);
        final dueStr = formatDateForInput(due);
        final nextStr = formatDateForInput(
          calculateNextDueDate(due, p.frequency),
        );
        p = p.copyWith(lastGenerated: dueStr, nextDueDate: nextStr);
        due = parseLocalDate(nextStr);
        changed = true;
        addNotification(
          'Recurring ${p.type == TransactionType.income ? 'credit' : 'charge'}: ${p.note}',
          p.amount,
          'success',
        );
      }
      updatedProfiles.add(p);
    }

    if (changed) {
      transactions = [...newTx, ...transactions];
      recurringProfiles = updatedProfiles;
      _save('transactions', transactions.map((e) => e.toJson()).toList());
      _save(
        'recurringProfiles',
        recurringProfiles.map((e) => e.toJson()).toList(),
      );

      if (newTx.length == 1) {
        final name = newTx.first.note.replaceAll(' (Recurring)', '');
        showToast(
          'Recurring Charge: $name ${formatCurrency(newTx.first.amount, settings.currency)}',
        );
      } else {
        final items = newTx
            .take(2)
            .map(
              (t) =>
                  '${t.note.replaceAll(' (Recurring)', '')} ${formatCurrency(t.amount, settings.currency)}',
            )
            .join(', ');
        showToast('Recurring Charges: $items${newTx.length > 2 ? '...' : ''}');
      }
    }
  }

  // --- CRUD Handlers ---
  Future<void> saveTransaction({
    String? editingId,
    RecurringProfile? editingRecurring,
    required double amount,
    required TransactionType type,
    required String categoryId,
    required String date,
    required String note,
    String? receiptUri,
    String? walletId,
    String? transferWalletId,
    CurrencyCode? originalCurrency,
    double? originalAmount,
    double? exchangeRate,
    RecurrenceFrequency? frequency,
    List<int> reminderDays = const [],
  }) async {
    String? savedReceipt = receiptUri;
    if (savedReceipt != null && savedReceipt.isNotEmpty) {
      savedReceipt = await saveReceiptImage(savedReceipt);
    }

    if (editingId != null) {
      transactions = transactions.map((t) {
        if (t.id != editingId) return t;
        return t.copyWith(
          amount: amount,
          type: type,
          categoryId: categoryId,
          date: date,
          note: note,
          receiptUri: savedReceipt,
          walletId: walletId,
          transferWalletId: transferWalletId,
          originalCurrency: originalCurrency,
          originalAmount: originalAmount,
          exchangeRate: exchangeRate,
        );
      }).toList();
    } else if (editingRecurring != null) {
      recurringProfiles = recurringProfiles.map((p) {
        if (p.id != editingRecurring.id) return p;
        return p.copyWith(
          frequency: frequency ?? p.frequency,
          amount: amount,
          type: type,
          categoryId: categoryId,
          note: note.isNotEmpty ? note : p.note,
          reminderDays: reminderDays,
          nextDueDate: date,
        );
      }).toList();
      _save(
        'recurringProfiles',
        recurringProfiles.map((e) => e.toJson()).toList(),
      );
      await NotificationService.instance.scheduleExactSubscriptionReminders(
        recurringProfiles,
        settings,
      );
    } else {
      final newT = Transaction(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        amount: amount,
        type: type,
        categoryId: categoryId,
        date: date,
        note: note,
        receiptUri: savedReceipt,
        walletId: walletId,
        transferWalletId: transferWalletId,
        originalCurrency: originalCurrency,
        originalAmount: originalAmount,
        exchangeRate: exchangeRate,
      );
      transactions = [newT, ...transactions];

      if (frequency != null) {
        final nextDue = formatDateForInput(
          calculateNextDueDate(parseLocalDate(date), frequency),
        );
        final profile = RecurringProfile(
          id: '${DateTime.now().millisecondsSinceEpoch}-rec',
          frequency: frequency,
          lastGenerated: date,
          nextDueDate: nextDue,
          amount: amount,
          type: type,
          categoryId: categoryId,
          note: note.isNotEmpty ? note : 'Recurring Item',
          reminderDays: reminderDays,
        );
        recurringProfiles = [...recurringProfiles, profile];
        _save(
          'recurringProfiles',
          recurringProfiles.map((e) => e.toJson()).toList(),
        );
        await NotificationService.instance.scheduleExactSubscriptionReminders(
          recurringProfiles,
          settings,
        );
      }
    }

    _save('transactions', transactions.map((e) => e.toJson()).toList());
    _syncNotifications();
    await _checkBudgetAlerts();
    notifyListeners();
  }

  void deleteTransaction(String id) {
    transactions = transactions.where((t) => t.id != id).toList();
    _save('transactions', transactions.map((e) => e.toJson()).toList());
    _syncNotifications();
    notifyListeners();
  }

  // Categories
  void saveCategory(Category newCat, {String? editingId}) {
    if (editingId != null) {
      categories = categories
          .map((c) => c.id == editingId ? newCat.copyWith(id: c.id) : c)
          .toList();
    } else {
      final slug = newCat.name.toLowerCase().replaceAll(RegExp(r'\s+'), '_');
      final suffix = DateTime.now().millisecondsSinceEpoch.toString();
      final id = '${slug}_${suffix.substring(suffix.length - 4)}';
      categories = [...categories, newCat.copyWith(id: id)];
    }
    _save('categories', categories.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void deleteCategory(String id) {
    if (id == 'other' || id == 'salary') return;
    categories = categories.where((c) => c.id != id).toList();
    _save('categories', categories.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void reorderCategory(String id, bool moveUp) {
    final idx = categories.indexWhere((c) => c.id == id);
    if (idx < 0) return;
    final cat = categories[idx];
    final sameType = categories.where((c) => c.type == cat.type).toList();
    final localIdx = sameType.indexWhere((c) => c.id == id);

    if (moveUp && localIdx > 0) {
      final swapCat = sameType[localIdx - 1];
      final swapIdx = categories.indexWhere((c) => c.id == swapCat.id);
      categories[idx] = swapCat;
      categories[swapIdx] = cat;
    } else if (!moveUp && localIdx < sameType.length - 1) {
      final swapCat = sameType[localIdx + 1];
      final swapIdx = categories.indexWhere((c) => c.id == swapCat.id);
      categories[idx] = swapCat;
      categories[swapIdx] = cat;
    } else {
      return;
    }
    _save('categories', categories.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void bulkUpdateBudgets(Map<String, double> budgets) {
    categories = categories.map((c) {
      if (budgets.containsKey(c.id)) {
        return c.copyWith(budget: budgets[c.id]);
      }
      return c;
    }).toList();
    _save('categories', categories.map((e) => e.toJson()).toList());
    _syncNotifications();
    notifyListeners();
  }

  // Goals
  void addGoal(String name, double target, {String? targetDate}) {
    final goal = SavingsGoal(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
      targetAmount: target,
      currentAmount: 0,
      targetDate: targetDate,
    );
    goals = [...goals, goal];
    _save('goals', goals.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  bool updateGoalAmount(String id, double amountToAdd, bool syncWallet) {
    final goal = goals.where((g) => g.id == id).firstOrNull;
    if (goal == null) return false;

    if (syncWallet) {
      saveTransaction(
        amount: amountToAdd,
        type: TransactionType.expense,
        categoryId: 'system_goal_deposit',
        date: formatDateForInput(DateTime.now()),
        note: 'Saved for ${goal.name}',
      );
    }

    final newAmount = goal.currentAmount + amountToAdd;
    if (newAmount >= goal.targetAmount) {
      final msg = 'You reached your savings goal: ${goal.name}.';
      addNotification(
        'Goal Reached: ${goal.name}',
        goal.targetAmount,
        'success',
      );
      if (settings.enableSystemNotifications) {
        NotificationService.instance.sendSystemNotification(
          'Goal Reached!',
          msg,
        );
      }
      goals = goals.where((g) => g.id != id).toList();
      removeNotificationsByReference('goal-$id');
      _save('goals', goals.map((e) => e.toJson()).toList());
      notifyListeners();
      return true;
    } else {
      goals = goals
          .map((g) => g.id == id ? g.copyWith(currentAmount: newAmount) : g)
          .toList();
      _save('goals', goals.map((e) => e.toJson()).toList());
      notifyListeners();
      return false;
    }
  }

  void deleteGoal(String id) {
    goals = goals.where((g) => g.id != id).toList();
    removeNotificationsByReference('goal-$id');
    _save('goals', goals.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  // Subscriptions
  void deleteRecurringProfile(String id) {
    recurringProfiles = recurringProfiles.where((p) => p.id != id).toList();
    _save(
      'recurringProfiles',
      recurringProfiles.map((e) => e.toJson()).toList(),
    );
    NotificationService.instance.scheduleExactSubscriptionReminders(
      recurringProfiles,
      settings,
    );
    notifyListeners();
  }

  // Debts
  void addDebt(String person, double amount, String type, {String? dueDate}) {
    final debt = Debt(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      person: person,
      amount: amount,
      type: type,
      dueDate: dueDate?.isNotEmpty == true ? dueDate : null,
    );
    debts = [...debts, debt];
    _save('debts', debts.map((e) => e.toJson()).toList());
    _syncNotifications();
    NotificationService.instance.scheduleExactDebtReminders(debts, settings);
    notifyListeners();
  }

  bool repayDebt(String id, double amount, bool syncWallet) {
    final debt = debts.where((d) => d.id == id).firstOrNull;
    if (debt == null) return false;

    if (syncWallet) {
      saveTransaction(
        amount: amount,
        type: debt.type == 'owes_me'
            ? TransactionType.income
            : TransactionType.expense,
        categoryId: 'system_debt_balance',
        date: formatDateForInput(DateTime.now()),
        note:
            'Debt ${debt.type == 'owes_me' ? 'received from' : 'paid to'} ${debt.person}',
      );
    }

    final newPaid = debt.paidAmount + amount;
    if (newPaid >= debt.amount) {
      final typeLabel = debt.type == 'owes_me' ? 'Received from' : 'Paid to';
      final msg = 'Record with ${debt.person} completed and removed.';
      addNotification(
        'Debt Settled: $typeLabel ${debt.person}',
        debt.amount,
        'success',
      );
      if (settings.enableSystemNotifications) {
        NotificationService.instance.sendSystemNotification(
          'Debt Settled',
          msg,
        );
      }
      debts = debts.where((d) => d.id != id).toList();
      removeNotificationsByReference('debt-alert-$id');
      _save('debts', debts.map((e) => e.toJson()).toList());
      NotificationService.instance.scheduleExactDebtReminders(debts, settings);
      notifyListeners();
      return true;
    } else {
      debts = debts
          .map((d) => d.id == id ? d.copyWith(paidAmount: newPaid) : d)
          .toList();
      _save('debts', debts.map((e) => e.toJson()).toList());
      _syncNotifications();
      notifyListeners();
      return false;
    }
  }

  void forceCompleteDebt(String id) {
    final debt = debts.where((d) => d.id == id).firstOrNull;
    if (debt != null) {
      addNotification(
        'Debt Marked Complete: ${debt.person}',
        debt.amount,
        'success',
      );
      removeNotificationsByReference('debt-alert-$id');
      debts = debts.where((d) => d.id != id).toList();
      _save('debts', debts.map((e) => e.toJson()).toList());
      NotificationService.instance.scheduleExactDebtReminders(debts, settings);
      notifyListeners();
    }
  }

  void deleteDebt(String id) {
    debts = debts.where((d) => d.id != id).toList();
    removeNotificationsByReference('debt-alert-$id');
    _save('debts', debts.map((e) => e.toJson()).toList());
    NotificationService.instance.scheduleExactDebtReminders(debts, settings);
    notifyListeners();
  }

  void editDebt(
    String id, {
    double? amount,
    String? dueDate,
    bool? reminderEnabled,
  }) {
    debts = debts.map((d) {
      if (d.id != id) return d;
      return d.copyWith(
        amount: amount ?? d.amount,
        dueDate: dueDate ?? d.dueDate,
        reminderEnabled: reminderEnabled ?? d.reminderEnabled,
      );
    }).toList();
    _save('debts', debts.map((e) => e.toJson()).toList());
    _syncNotifications();
    NotificationService.instance.scheduleExactDebtReminders(debts, settings);
    notifyListeners();
  }

  // Assets
  void saveAsset({
    String? editingId,
    required String name,
    required double amount,
    required AssetType type,
    String? note,
  }) {
    if (editingId != null) {
      assets = assets.map((a) {
        if (a.id != editingId) return a;
        return a.copyWith(
          name: name,
          amount: amount,
          type: type,
          note: note,
          lastUpdated: DateTime.now().toIso8601String(),
        );
      }).toList();
    } else {
      assets = [
        ...assets,
        Asset(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          name: name,
          amount: amount,
          type: type,
          note: note,
          currency: settings.currency.name,
          lastUpdated: DateTime.now().toIso8601String(),
        ),
      ];
    }
    _save('assets', assets.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  void deleteAsset(String id) {
    assets = assets.where((a) => a.id != id).toList();
    _save('assets', assets.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  // Wallets
  void saveWallet({
    String? editingId,
    required String name,
    required String icon,
    required String color,
    required bool excludeFromTotal,
  }) {
    if (editingId != null) {
      wallets = wallets.map((w) {
        if (w.id != editingId) return w;
        return w.copyWith(
          name: name,
          icon: icon,
          color: color,
          excludeFromTotal: excludeFromTotal,
        );
      }).toList();
    } else {
      wallets = [
        ...wallets,
        Wallet(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          name: name,
          icon: icon,
          color: color,
          excludeFromTotal: excludeFromTotal,
        ),
      ];
    }
    _save('wallets', wallets.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  // Split Bill
  Future<String> saveSplitShare({
    required double amount,
    required String note,
    bool createDebt = false,
    List<String> debtors = const [],
  }) async {
    await saveTransaction(
      amount: amount,
      type: TransactionType.expense,
      categoryId: 'shopping',
      date: formatDateForInput(DateTime.now()),
      note: note,
    );
    var message = 'Your share has been saved as an expense.';
    if (createDebt && debtors.isNotEmpty) {
      for (final person in debtors) {
        addDebt(person, amount, 'owes_me');
      }
      if (debtors.length == 1) {
        message +=
            '\n\nA debt of ${formatCurrency(amount, settings.currency)} to collect from ${debtors.first} was added.';
      } else {
        message +=
            '\n\n${debtors.length} separate debts of ${formatCurrency(amount, settings.currency)} were added.';
      }
    }
    return message;
  }

  // Smart Input Processing
  SmartParseResult? processSmartInput(String rawText) {
    return processSmartResult(
      rawText,
      parseSmartInput(rawText, categories: categories),
    );
  }

  SmartParseResult? processSmartResult(
    String rawText,
    SmartParseResult result, {
    bool userMessageAlreadyAdded = false,
  }) {
    if (!userMessageAlreadyAdded) addSmartUserMessage(rawText);

    if (result.isQuery) {
      var responseText =
          'I can summarize spending, check category budgets, or tell you your balance.';
      final now = DateTime.now();

      if (result.queryType == 'balance') {
        responseText =
            'Your current total balance is ${formatCurrency(balance, settings.currency)}.';
      } else if (result.queryType == 'spend_total' ||
          result.queryType == 'spend_category' ||
          result.queryType == 'spend_breakdown') {
        var relevantTx = transactions.where(
          (t) => t.type == TransactionType.expense,
        );

        if (result.timePeriod == 'today') {
          final todayStr = formatDateForInput(now);
          relevantTx = relevantTx.where((t) => t.date == todayStr);
        } else if (result.timePeriod == 'week') {
          final start = getStartOfWeek(now);
          relevantTx = relevantTx.where(
            (t) => !parseLocalDate(t.date).isBefore(start),
          );
        } else if (result.timePeriod == 'month') {
          relevantTx = relevantTx.where((t) {
            final d = parseLocalDate(t.date);
            return d.month == now.month && d.year == now.year;
          });
        } else if (result.timePeriod == 'year') {
          relevantTx = relevantTx.where(
            (t) => parseLocalDate(t.date).year == now.year,
          );
        }

        final timeLabel = switch (result.timePeriod) {
          'today' => 'today',
          'week' => 'this week',
          'year' => 'this year',
          'all' => 'all time',
          _ => 'this month',
        };

        if (result.queryType == 'spend_category' &&
            result.queryTarget != null) {
          relevantTx = relevantTx.where(
            (t) => t.categoryId == result.queryTarget,
          );
          final catName =
              categories
                  .where((c) => c.id == result.queryTarget)
                  .firstOrNull
                  ?.name ??
              'that category';
          final sum = relevantTx.fold(0.0, (s, t) => s + t.amount);
          responseText =
              'You spent ${formatCurrency(sum, settings.currency)} on $catName $timeLabel.';
        } else if (result.queryType == 'spend_breakdown') {
          final totals = <String, double>{};
          for (final transaction in relevantTx) {
            totals.update(
              transaction.categoryId,
              (total) => total + transaction.amount,
              ifAbsent: () => transaction.amount,
            );
          }
          final ranked = totals.entries.toList()
            ..sort((left, right) => right.value.compareTo(left.value));
          if (ranked.isEmpty) {
            responseText = 'You have no recorded expenses $timeLabel.';
          } else {
            final topCategories = ranked
                .take(5)
                .map((entry) {
                  final name =
                      categories
                          .where((category) => category.id == entry.key)
                          .firstOrNull
                          ?.name ??
                      'Other';
                  return '$name ${formatCurrency(entry.value, settings.currency)}';
                })
                .join(', ');
            final total = relevantTx.fold(0.0, (sum, t) => sum + t.amount);
            responseText =
                'Your top spending categories $timeLabel: $topCategories. '
                'Total: ${formatCurrency(total, settings.currency)}.';
          }
        } else {
          final sum = relevantTx.fold(0.0, (s, t) => s + t.amount);
          responseText =
              'You spent a total of ${formatCurrency(sum, settings.currency)} $timeLabel.';
        }
      } else if (result.queryType == 'budget_status') {
        final budgetedCategories = categories.where((category) {
          return category.type == TransactionType.expense &&
              (category.budget ?? 0) > 0 &&
              (result.queryTarget == null || category.id == result.queryTarget);
        }).toList();
        if (budgetedCategories.isEmpty) {
          final categoryName = categories
              .where((category) => category.id == result.queryTarget)
              .firstOrNull
              ?.name;
          responseText = categoryName == null
              ? 'No expense budgets are set yet. Try “set food budget to 500.”'
              : 'No budget is set for $categoryName yet. Try “set $categoryName budget to 500.”';
        } else {
          final budgetedIds = budgetedCategories.map((c) => c.id).toSet();
          final monthExpenses = transactions
              .where((t) {
                final d = parseLocalDate(t.date);
                return t.type == TransactionType.expense &&
                    d.month == now.month &&
                    d.year == now.year &&
                    budgetedIds.contains(t.categoryId);
              })
              .fold(0.0, (sum, t) => sum + t.amount);
          final totalBudget = budgetedCategories.fold(
            0.0,
            (sum, category) => sum + category.budget!,
          );
          final remaining = totalBudget - monthExpenses;
          final budgetLabel = result.queryTarget == null
              ? 'across ${budgetedCategories.length} category budgets'
              : 'for ${budgetedCategories.first.name}';
          if (remaining < 0) {
            responseText =
                'You are over budget by ${formatCurrency(remaining.abs(), settings.currency)} $budgetLabel this month.';
          } else {
            responseText =
                "You've spent ${formatCurrency(monthExpenses, settings.currency)} of "
                '${formatCurrency(totalBudget, settings.currency)} $budgetLabel this month, '
                '${formatCurrency(remaining, settings.currency)} left.';
          }
        }
      }

      _addSmartReply(responseText);
      return null;
    }

    if (result.isBudgetUpdate) {
      final category = categories.where((item) {
        return item.id == result.categoryId &&
            item.type == TransactionType.expense;
      }).firstOrNull;
      if (result.amount <= 0) {
        _addSmartReply(
          'What monthly amount should I set? For example, “set food budget to 500.”',
        );
      } else if (category == null) {
        _addSmartReply(
          'Which expense category should I budget for? Try “set food budget to 500.”',
        );
      } else {
        bulkUpdateBudgets({category.id: result.amount});
        _addSmartReply(
          '${category.name} monthly budget set to '
          '${formatCurrency(result.amount, settings.currency)}.',
        );
      }
      return null;
    }

    if (result.amount <= 0 || !result.amount.isFinite) {
      _addSmartReply(
        'I can answer spending and budget questions, set an expense-category budget, '
        'or prepare a transaction. Try “what did I spend money on?” or “coffee 25.”',
      );
      return null;
    }

    pendingSmartData = result;
    _addSmartReply(
      'Opening the editor to log ${result.type == TransactionType.income ? 'income' : 'an expense'} '
      'of ${formatCurrency(result.amount, settings.currency)}...',
    );
    return result;
  }

  void _addSmartReply(String text) {
    smartMessages = [...smartMessages, SmartMessage(text: text, isUser: false)];
    notifyListeners();
  }

  void addSmartUserMessage(String text) {
    smartMessages = [...smartMessages, SmartMessage(text: text, isUser: true)];
    notifyListeners();
  }

  void addSmartAssistantMessage(String text) => _addSmartReply(text);

  Map<String, Object?> groqFinancialContext() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    Map<String, Object?> summarize(Iterable<Transaction> periodTransactions) {
      final totals = <String, double>{};
      var total = 0.0;
      var income = 0.0;
      var count = 0;
      for (final transaction in periodTransactions) {
        final date = parseLocalDate(transaction.date);
        if (date.isAfter(today)) continue;
        if (transaction.type == TransactionType.income) {
          income += transaction.amount;
          continue;
        }
        if (transaction.type != TransactionType.expense) continue;
        total += transaction.amount;
        count++;
        totals.update(
          transaction.categoryId,
          (amount) => amount + transaction.amount,
          ifAbsent: () => transaction.amount,
        );
      }

      final rankedTotals = totals.entries.toList()
        ..sort((left, right) => right.value.compareTo(left.value));
      return {
        'totalIncome': income,
        'totalExpenses': total,
        'expenseCount': count,
        'byCategory': rankedTotals.take(12).map((entry) {
          final categoryName =
              categories
                  .where((category) => category.id == entry.key)
                  .firstOrNull
                  ?.name ??
              'Other';
          return {'category': categoryName, 'amount': entry.value};
        }).toList(),
      };
    }

    final monthTransactions = transactions.where((transaction) {
      final date = parseLocalDate(transaction.date);
      return date.year == now.year && date.month == now.month;
    });
    final yearTransactions = transactions.where((transaction) {
      return parseLocalDate(transaction.date).year == now.year;
    });
    final currentMonthSpending = <String, double>{};
    for (final transaction in monthTransactions) {
      if (transaction.type != TransactionType.expense ||
          parseLocalDate(transaction.date).isAfter(today)) {
        continue;
      }
      currentMonthSpending.update(
        transaction.categoryId,
        (amount) => amount + transaction.amount,
        ifAbsent: () => transaction.amount,
      );
    }
    final budgets = categories
        .where(
          (category) =>
              category.type == TransactionType.expense &&
              (category.budget ?? 0) > 0,
        )
        .map((category) {
          return {
            'category': category.name,
            'monthlyBudget': category.budget,
            'spentThisMonth': currentMonthSpending[category.id] ?? 0.0,
          };
        })
        .toList();

    return {
      'currency': settings.currency.name,
      'asOf': formatDateForInput(today),
      'currentBalance': balance,
      'monthToDate': summarize(monthTransactions),
      'yearToDate': summarize(yearTransactions),
      'monthlyBudgets': budgets,
    };
  }

  Future<bool> exportReportPdf() async {
    return generatePdfReport(
      filteredReportData,
      categories,
      viewDate,
      reportPeriod,
      settings.currency,
    );
  }
}
