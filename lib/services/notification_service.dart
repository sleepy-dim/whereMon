import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import '../models/types.dart';
import '../utils/formatters.dart';

class NotificationActions {
  static const String addExpense = 'ADD_EXPENSE';
  static const String addIncome = 'ADD_INCOME';
  static const String viewReports = 'VIEW_REPORTS';
  static const String dismiss = 'DISMISS';
  static const String home = 'HOME';
}

typedef NotificationActionCallback = void Function(
  String actionId,
  Map<String, dynamic>? data,
);

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  NotificationActionCallback? _onAction;

  static const int persistentNotificationId = 999001;
  static const String _silentChannelId = 'silent_alerts_v3';
  static const String _reminderChannelId = 'important_reminders_v1';
  static const String _persistentChannelId = 'persistent_quick_add_v1';

  void setActionHandler(NotificationActionCallback callback) {
    _onAction = callback;
  }

  Future<void> init() async {
    if (_initialized || kIsWeb) return;
    tz_data.initializeTimeZones();

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinInit = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: false,
      requestSoundPermission: true,
    );
    const linuxInit = LinuxInitializationSettings(
      defaultActionName: 'Open notification',
    );

    const initSettings = InitializationSettings(
      android: androidInit,
      iOS: darwinInit,
      macOS: darwinInit,
      linux: linuxInit,
    );

    await _plugin.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: (response) {
        final actionId = response.actionId?.isNotEmpty == true
            ? response.actionId!
            : 'TAP';
        Map<String, dynamic>? payload;
        if (response.payload != null && response.payload!.isNotEmpty) {
          try {
            payload = jsonDecode(response.payload!) as Map<String, dynamic>;
          } catch (_) {}
        }
        _onAction?.call(actionId, payload);
      },
    );

    _initialized = true;
  }

  Future<bool> requestPermissions() async {
    if (kIsWeb) return false;
    await init();
    if (Platform.isAndroid) {
      final androidImpl = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final granted = await androidImpl?.requestNotificationsPermission();
      return granted ?? true;
    }
    if (Platform.isIOS) {
      final iosImpl = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      final granted = await iosImpl?.requestPermissions(
        alert: true,
        badge: false,
        sound: true,
      );
      return granted ?? false;
    }
    return true;
  }

  Future<void> sendSystemNotification(
    String title,
    String body, {
    Map<String, dynamic>? data,
    bool quickAddActions = false,
  }) async {
    if (kIsWeb) return;
    await init();

    final actions = quickAddActions
        ? <AndroidNotificationAction>[
            const AndroidNotificationAction(
              NotificationActions.home,
              'Home',
              showsUserInterface: true,
            ),
            const AndroidNotificationAction(
              NotificationActions.addIncome,
              '+ Income',
              showsUserInterface: true,
            ),
            const AndroidNotificationAction(
              NotificationActions.addExpense,
              '+ Expense',
              showsUserInterface: true,
            ),
          ]
        : null;

    final androidDetails = AndroidNotificationDetails(
      _silentChannelId,
      'Confirmations & Alerts (Silent)',
      importance: Importance.min,
      priority: Priority.min,
      playSound: false,
      enableVibration: false,
      actions: actions,
    );

    final details = NotificationDetails(
      android: androidDetails,
      iOS: const DarwinNotificationDetails(presentSound: false),
    );

    await _plugin.show(
      id: DateTime.now().millisecondsSinceEpoch.remainder(100000),
      title: title,
      body: body,
      notificationDetails: details,
      payload: data != null ? jsonEncode(data) : null,
    );
  }

  Future<void> sendReminderNotification(String title, String body) async {
    if (kIsWeb) return;
    await init();

    final androidDetails = AndroidNotificationDetails(
      _reminderChannelId,
      'Important Reminders',
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
    );

    final details = NotificationDetails(
      android: androidDetails,
      iOS: const DarwinNotificationDetails(presentSound: true),
    );

    await _plugin.show(
      id: DateTime.now().millisecondsSinceEpoch.remainder(100000),
      title: title,
      body: body,
      notificationDetails: details,
    );
  }

  Future<void> sendQuickAddNotification(String title, String body) async {
    await sendSystemNotification(title, body, quickAddActions: true);
  }

  Future<void> showPersistentNotification() async {
    if (kIsWeb || !Platform.isAndroid) return;
    await init();

    final androidDetails = AndroidNotificationDetails(
      _persistentChannelId,
      'Quick Add Bar',
      importance: Importance.low,
      priority: Priority.low,
      ongoing: true,
      autoCancel: false,
      playSound: false,
      actions: const [
        AndroidNotificationAction(
          NotificationActions.home,
          'Home',
          showsUserInterface: true,
        ),
        AndroidNotificationAction(
          NotificationActions.addIncome,
          '+ Income',
          showsUserInterface: true,
        ),
        AndroidNotificationAction(
          NotificationActions.addExpense,
          '+ Expense',
          showsUserInterface: true,
        ),
      ],
    );

    await _plugin.show(
      id: persistentNotificationId,
      title: 'Where Money',
      body: 'Tap to quickly log an expense or income',
      notificationDetails: NotificationDetails(android: androidDetails),
    );
  }

  Future<void> cancelPersistentNotification() async {
    if (kIsWeb) return;
    await init();
    await _plugin.cancel(id: persistentNotificationId);
  }

  Future<void> scheduleExactDebtReminders(
    List<Debt> debts,
    AppSettings settings,
  ) async {
    if (kIsWeb || !settings.enableDebtReminders) return;
    await init();

    // Cancel existing debt reminders (IDs 100000..199999)
    final pending = await _plugin.pendingNotificationRequests();
    for (final req in pending) {
      if (req.id >= 100000 && req.id < 200000) {
        await _plugin.cancel(id: req.id);
      }
    }

    int idx = 0;
    for (final d in debts) {
      if (d.dueDate == null || d.dueDate!.isEmpty || d.completed || !d.reminderEnabled) {
        continue;
      }
      final dueBase = parseLocalDate(d.dueDate!);
      final due = DateTime(
        dueBase.year,
        dueBase.month,
        dueBase.day,
        9,
        0,
        (idx * 2) % 60,
      );
      idx++;
      final now = DateTime.now();
      final isOwesMe = d.type == 'owes_me';

      final eve = due.subtract(const Duration(days: 1));
      if (eve.isAfter(now)) {
        final eveTitle = isOwesMe
            ? 'Reminder: Collect from ${d.person} tomorrow'
            : 'Reminder: Pay ${d.person} tomorrow';
        final eveBody = isOwesMe
            ? '${d.person} owes you ${formatCurrency(d.amount, settings.currency)} — due tomorrow'
            : 'You owe ${d.person} ${formatCurrency(d.amount, settings.currency)} — due tomorrow';
        await _scheduleAt(100000 + (idx * 2), eveTitle, eveBody, eve);
      }

      if (due.isAfter(now)) {
        final title = isOwesMe
            ? 'Collect from ${d.person}'
            : 'Pay ${d.person}';
        final body = isOwesMe
            ? '${d.person} owes you ${formatCurrency(d.amount, settings.currency)} — due today!'
            : 'You owe ${d.person} ${formatCurrency(d.amount, settings.currency)} — due today!';
        await _scheduleAt(100001 + (idx * 2), title, body, due);
      }
    }
  }

  Future<void> scheduleExactSubscriptionReminders(
    List<RecurringProfile> profiles,
    AppSettings settings,
  ) async {
    if (kIsWeb) return;
    await init();

    final pending = await _plugin.pendingNotificationRequests();
    for (final req in pending) {
      if (req.id >= 200000 && req.id < 300000) {
        await _plugin.cancel(id: req.id);
      }
    }

    int idx = 0;
    for (final p in profiles) {
      if (p.nextDueDate.isEmpty || p.reminderDays.isEmpty) continue;
      final due = parseLocalDate(p.nextDueDate);
      for (final daysBefore in p.reminderDays) {
        final reminderDate = DateTime(
          due.year,
          due.month,
          due.day - daysBefore,
          9,
          0,
          (idx * 2) % 60,
        );
        idx++;
        if (reminderDate.isAfter(DateTime.now())) {
          final title =
              'Upcoming ${p.type == TransactionType.expense ? 'Payment' : 'Income'}: ${p.note}';
          final body =
              '${formatCurrency(p.amount, settings.currency)} is due in $daysBefore ${daysBefore == 1 ? 'day' : 'days'}.';
          await _scheduleAt(200000 + idx, title, body, reminderDate);
        }
      }
    }
  }

  Future<void> _scheduleAt(
    int id,
    String title,
    String body,
    DateTime when,
  ) async {
    try {
      final tzWhen = tz.TZDateTime.from(when, tz.local);
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: tzWhen,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            _reminderChannelId,
            'Important Reminders',
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(presentSound: true),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } catch (e) {
      debugPrint('Could not schedule notification: $e');
    }
  }

  Future<void> cancelAllScheduledReminders() async {
    if (kIsWeb) return;
    await init();
    final pending = await _plugin.pendingNotificationRequests();
    for (final req in pending) {
      if (req.id >= 100000 && req.id < 300000) {
        await _plugin.cancel(id: req.id);
      }
    }
  }
}
