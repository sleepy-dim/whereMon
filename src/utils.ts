
import AsyncStorage from '@react-native-async-storage/async-storage';
import * as FileSystem from 'expo-file-system/legacy';
import * as Notifications from 'expo-notifications';
import * as Sharing from 'expo-sharing';
import { Platform } from 'react-native';
import WhereMoneyNotificationModule from '../modules/where-money-notification';
import { AppSettings, Category, CurrencyCode, Debt, RecurringProfile, Transaction, Wallet } from './types';

export const formatCurrency = (amount: number, currency: CurrencyCode = 'USD') => {
  // Intl is supported in modern React Native (Hermes), but we add a fallback for older JSC engines
  let locale = 'en-US';
  switch (currency) {
    case 'EUR': locale = 'de-DE'; break;
    case 'GBP': locale = 'en-GB'; break;
    case 'JPY': locale = 'ja-JP'; break;
    case 'INR': locale = 'en-IN'; break;
    case 'PKR': locale = 'ur-PK'; break;
    case 'SAR': locale = 'ar-SA'; break;
    case 'AED': locale = 'ar-AE'; break;
    case 'CAD': locale = 'en-CA'; break;
    case 'AUD': locale = 'en-AU'; break;
    default: locale = 'en-US';
  }

  try {
    return new Intl.NumberFormat(locale, {
      style: 'currency',
      currency: currency,
      minimumFractionDigits: 0,
      maximumFractionDigits: 0,
    }).format(amount);
  } catch (e) {
    // Fallback for environments without full Intl support
    const symbolMap: Record<string, string> = { USD: '$', EUR: '€', GBP: '£', JPY: '¥', INR: '₹', PKR: 'Rs ', SAR: 'SAR ', AED: 'AED ', CAD: 'CA$', AUD: 'A$' };
    const symbol = symbolMap[currency] || '$';
    return `${symbol}${amount.toFixed(0)}`;
  }
};

export const parseLocalDate = (dateStr: string) => {
  if (!dateStr) return new Date();
  const [year, month, day] = dateStr.split('-').map(Number);
  return new Date(year, month - 1, day);
};

export const groupTransactionsByDate = (transactions: Transaction[]) => {
  const groups: Record<string, Transaction[]> = {};
  transactions.forEach(t => {
    // t.date is YYYY-MM-DD. Use it directly as key to avoid timezone shifts.
    const dateKey = t.date;
    if (!groups[dateKey]) groups[dateKey] = [];
    groups[dateKey].push(t);
  });

  return Object.entries(groups)
    .sort((a, b) => b[0].localeCompare(a[0])) // Sort by date string descending
    .map(([date, items]) => ({
      date,
      data: items, // Using 'data' for SectionList compatibility
      totalIncome: items.filter(t => t.type === 'income').reduce((sum, t) => sum + t.amount, 0),
      totalExpense: items.filter(t => t.type === 'expense').reduce((sum, t) => sum + t.amount, 0),
    }));
};

export const formatDateForInput = (d: Date) => {
  const year = d.getFullYear();
  const month = String(d.getMonth() + 1).padStart(2, '0');
  const day = String(d.getDate()).padStart(2, '0');
  return `${year}-${month}-${day}`;
};

export const getStartOfWeek = (date: Date) => {
  const d = new Date(date);
  const day = d.getDay();
  const diff = d.getDate() - day + (day === 0 ? -6 : 1); // adjust when day is sunday
  return new Date(d.setDate(diff));
};

export const getEndOfWeek = (date: Date) => {
  const d = getStartOfWeek(date);
  d.setDate(d.getDate() + 6);
  return d;
};

export const calculateNextDueDate = (currentDate: Date, frequency: 'daily' | 'weekly' | 'monthly' | 'yearly') => {
  const next = new Date(currentDate);
  if (frequency === 'daily') next.setDate(next.getDate() + 1);
  if (frequency === 'weekly') next.setDate(next.getDate() + 7);
  if (frequency === 'monthly') next.setMonth(next.getMonth() + 1);
  if (frequency === 'yearly') next.setFullYear(next.getFullYear() + 1);
  return next;
};


// Notification Action Identifiers
export const NotificationActions = {
  ADD_EXPENSE: 'ADD_EXPENSE',
  ADD_INCOME: 'ADD_INCOME',
  VIEW_REPORTS: 'VIEW_REPORTS',
  DISMISS: 'DISMISS',
} as const;

// Notification Category Identifiers
export const NotificationCategories = {
  QUICK_ADD: 'QUICK_ADD',
  REMINDER: 'REMINDER',
  ALERT: 'ALERT',
} as const;

Notifications.setNotificationHandler({
  handleNotification: async () => {
    // shouldShowAlert: true is needed so the notification populates in the tray.
    // shouldShowBanner: false prevents the heads-up banner while app is in the foreground.
    return {
      shouldShowAlert: true,
      shouldPlaySound: false,
      shouldSetBadge: false,
      shouldShowBanner: false,
      shouldShowList: true,
    };
  },
});

// Setup notification categories with action buttons (call once on app startup)
export const setupNotificationCategories = async () => {
  if (Platform.OS === 'web') return;

  await Notifications.setNotificationCategoryAsync(NotificationCategories.QUICK_ADD, [
    {
      identifier: 'HOME',
      buttonTitle: '🏠 Home',
      options: { opensAppToForeground: true },
    },
    {
      identifier: NotificationActions.ADD_INCOME,
      buttonTitle: '💰 + Income',
      options: { opensAppToForeground: true },
    },
    {
      identifier: NotificationActions.ADD_EXPENSE,
      buttonTitle: '💸 + Expense',
      options: { opensAppToForeground: true },
    },
  ]);

  await Notifications.setNotificationCategoryAsync(NotificationCategories.REMINDER, [
    {
      identifier: NotificationActions.ADD_EXPENSE,
      buttonTitle: '💸 Log Expense',
      options: {
        opensAppToForeground: true,
      },
    },
    {
      identifier: NotificationActions.DISMISS,
      buttonTitle: '✓ Dismiss',
      options: {
        opensAppToForeground: false,
        isDestructive: true,
      },
    },
  ]);

  await Notifications.setNotificationCategoryAsync(NotificationCategories.ALERT, [
    {
      identifier: NotificationActions.VIEW_REPORTS,
      buttonTitle: '📊 View Reports',
      options: {
        opensAppToForeground: true,
      },
    },
  ]);
};

// Notification response callback type
type NotificationResponseCallback = (actionId: string, notificationData?: any) => void;

let notificationResponseCallback: NotificationResponseCallback | null = null;

// Set the callback for handling notification responses
export const setNotificationResponseHandler = (callback: NotificationResponseCallback) => {
  notificationResponseCallback = callback;
};

// Initialize notification response listener (call once on app startup)
export const initNotificationResponseListener = () => {
  if (Platform.OS === 'web') return;

  // Handle when user taps on notification or action button
  const subscription = Notifications.addNotificationResponseReceivedListener(response => {
    const actionId = response.actionIdentifier;
    const data = response.notification.request.content.data;
    // @ts-ignore
    const userText = response.userText;
    const finalData = userText ? { ...data, userText } : data;

    // Call the registered callback if available
    if (notificationResponseCallback) {
      // Default action is when user taps the notification itself
      if (actionId === Notifications.DEFAULT_ACTION_IDENTIFIER) {
        notificationResponseCallback('TAP', finalData);
      } else {
        notificationResponseCallback(actionId, finalData);
      }
    }
  });

  return subscription;
};

// Request notification permissions (call this on app startup)
export const requestNotificationPermissions = async () => {
  if (Platform.OS === 'web') {
    if ('Notification' in window && Notification.permission !== 'granted' && Notification.permission !== 'denied') {
      await Notification.requestPermission();
    }
    return;
  }

  const { status: existingStatus } = await Notifications.getPermissionsAsync();
  let finalStatus = existingStatus;

  if (existingStatus !== 'granted') {
    const { status } = await Notifications.requestPermissionsAsync();
    finalStatus = status;
  }

  if (finalStatus !== 'granted') {
    console.log('Notification permissions not granted');
    return false;
  }

  // Exact alarms permission (SCHEDULE_EXACT_ALARM) requires explicit opt-in on Android 13+.
  // Expo requires invoking intent manually or relying on manifest if using USE_EXACT_ALARM.
  // We added USE_EXACT_ALARM to app.json which resolves this immediately upon install for most cases.
  if (Platform.OS === 'android') {
    // Use a new channel ID so Android picks up the lowered importance.
    // The old channels are cached by Android and can't be downgraded, so delete them.
    try { await Notifications.deleteNotificationChannelAsync('default'); } catch (_) {}
    try { await Notifications.deleteNotificationChannelAsync('persistent_silent_v1'); } catch (_) {}
    try { await Notifications.deleteNotificationChannelAsync('silent_alerts_v2'); } catch (_) {}
    await Notifications.setNotificationChannelAsync('default_v2', {
      name: 'General',
      importance: Notifications.AndroidImportance.DEFAULT,
      vibrationPattern: [0, 250, 250, 250],
      lightColor: '#FF231F7C',
      sound: null,
    });
  }

  return true;
};

// Enhanced notification sender with category support
export const sendSystemNotification = async (
  title: string,
  body: string,
  options?: {
    category?: keyof typeof NotificationCategories;
    data?: Record<string, any>;
    onClick?: () => void;
    focusWindow?: boolean;
  }
) => {
  const { category, data, onClick, focusWindow = true } = options || {};

  // Mobile notifications using expo-notifications
  if (Platform.OS !== 'web') {
    try {
      const SILENT_CHANNEL = 'silent_alerts_v3';
      await Notifications.setNotificationChannelAsync(SILENT_CHANNEL, {
        name: 'Confirmations & Alerts (Silent)',
        importance: Notifications.AndroidImportance.MIN,
        sound: null,
        enableVibrate: false,
        showBadge: false,
      });

      await Notifications.scheduleNotificationAsync({
        content: {
          title,
          body,
          sound: false,
          priority: Notifications.AndroidNotificationPriority.MIN,
          categoryIdentifier: category ? NotificationCategories[category] : undefined,
          data: data || {},
          // @ts-ignore
          channelId: SILENT_CHANNEL,
        },
        trigger: {
          type: Notifications.SchedulableTriggerInputTypes.TIME_INTERVAL,
          seconds: 1,
        },
      });
    } catch (error) {
      console.error('Failed to send notification:', error);
    }
    return;
  }

  // Web notifications using browser API
  if ('Notification' in window) {
    const trigger = () => {
      // @ts-ignore
      const notif = new Notification(title, { body, icon: '/icon.png', tag: 'money-tracker', requireInteraction: true });
      if (onClick) {
        notif.onclick = (e) => {
          e.preventDefault();
          if (focusWindow) window.focus();
          notif.close();
          onClick();
        };
      }
    };

    if (Notification.permission === 'granted') {
      trigger();
    } else if (Notification.permission !== 'denied') {
      Notification.requestPermission().then(permission => {
        if (permission === 'granted') {
          trigger();
        }
      });
    }
  }
};

// Send a reminder notification with HIGH priority (for debt reminders, etc.)
export const sendReminderNotification = async (title: string, body: string) => {
  if (Platform.OS === 'web') return;

  try {
    const REMINDER_CHANNEL = 'important_reminders_v1';
    await Notifications.setNotificationChannelAsync(REMINDER_CHANNEL, {
      name: 'Important Reminders',
      importance: Notifications.AndroidImportance.HIGH,
      sound: 'default',
      enableVibrate: true,
      vibrationPattern: [0, 250, 250, 250],
    });

    await Notifications.scheduleNotificationAsync({
      content: {
        title,
        body,
        sound: 'default',
        priority: Notifications.AndroidNotificationPriority.HIGH,
        categoryIdentifier: NotificationCategories.REMINDER,
        // @ts-ignore
        channelId: REMINDER_CHANNEL,
      },
      trigger: {
        type: Notifications.SchedulableTriggerInputTypes.TIME_INTERVAL,
        seconds: 1,
      },
    });
  } catch (error) {
    console.error('Failed to send reminder notification:', error);
  }
};

// Quick helper to send a quick-add notification with expense/income buttons
export const sendQuickAddNotification = async (title: string, body: string) => {
  await sendSystemNotification(title, body, { category: 'QUICK_ADD' });
};

// Quick helper to send an alert notification (e.g., budget exceeded)
export const sendAlertNotification = async (title: string, body: string, data?: Record<string, any>) => {
  await sendSystemNotification(title, body, { category: 'ALERT', data });
};

// Schedule Exact Future Notifications for Debts
export const scheduleExactDebtReminders = async (debts: Debt[], settings: AppSettings) => {
  if (Platform.OS === 'web' || !settings.enableDebtReminders) return;

  try {
    // Create a dedicated HIGH channel for important reminders
    const REMINDER_CHANNEL = 'important_reminders_v1';
    await Notifications.setNotificationChannelAsync(REMINDER_CHANNEL, {
      name: 'Important Reminders',
      importance: Notifications.AndroidImportance.HIGH,
      sound: 'default',
      enableVibrate: true,
      vibrationPattern: [0, 250, 250, 250],
    });

    // Clear previously scheduled debt reminders
    const scheduled = await Notifications.getAllScheduledNotificationsAsync();
    for (const notif of scheduled) {
      if (notif.identifier.startsWith('debt-reminder-')) {
        await Notifications.cancelScheduledNotificationAsync(notif.identifier);
      }
    }

    // Schedule new future alarms
    let staggerOffset = 0;
    for (const d of debts) {
      if (d.dueDate && !d.completed && (d.reminderEnabled !== false)) {
        const due = parseLocalDate(d.dueDate);
        due.setHours(9, 0, staggerOffset % 60, 0);
        staggerOffset += 2; // Stagger exact hour by 2 seconds to avoid OS collapse

        const now = new Date();
        const isOwesMe = d.type === 'owes_me';

        // 1-day-before reminder
        const eve = new Date(due.getTime() - 24 * 60 * 60 * 1000);
        if (eve > now) {
          const eveTitle = isOwesMe
            ? `💰 Reminder: Collect from ${d.person} tomorrow`
            : `💸 Reminder: Pay ${d.person} tomorrow`;
          const eveBody = isOwesMe
            ? `${d.person} owes you ${formatCurrency(d.amount, settings.currency)} — due tomorrow`
            : `You owe ${d.person} ${formatCurrency(d.amount, settings.currency)} — due tomorrow`;

          await Notifications.scheduleNotificationAsync({
            identifier: `debt-reminder-${d.id}-eve`,
            content: {
              title: eveTitle, body: eveBody, sound: 'default',
              priority: Notifications.AndroidNotificationPriority.HIGH,
              // @ts-ignore
              channelId: REMINDER_CHANNEL,
            },
            trigger: { type: Notifications.SchedulableTriggerInputTypes.DATE, date: eve },
          });
        }

        // Due-date reminder
        if (due > now) {
          const title = isOwesMe
            ? `💰 Collect from ${d.person}`
            : `💸 Pay ${d.person}`;
          const body = isOwesMe
            ? `${d.person} owes you ${formatCurrency(d.amount, settings.currency)} — due today!`
            : `You owe ${d.person} ${formatCurrency(d.amount, settings.currency)} — due today!`;

          await Notifications.scheduleNotificationAsync({
            identifier: `debt-reminder-${d.id}`,
            content: {
              title, body, sound: 'default',
              priority: Notifications.AndroidNotificationPriority.HIGH,
              // @ts-ignore
              channelId: REMINDER_CHANNEL,
            },
            trigger: { type: Notifications.SchedulableTriggerInputTypes.DATE, date: due },
          });
        }
      }
    }
  } catch (error) {
    console.log("Could not schedule exact alarms. They are likely revoked or unsupported.", error);
  }
};

// Schedule Exact Future Notifications for Subscriptions/Recurring Profiles
export const scheduleExactSubscriptionReminders = async (profiles: RecurringProfile[], settings: AppSettings) => {
  if (Platform.OS === 'web') return;

  try {
    // 1. Clear previously scheduled subscription reminders
    const scheduled = await Notifications.getAllScheduledNotificationsAsync();
    for (const notif of scheduled) {
      if (notif.identifier.startsWith('sub-reminder-')) {
        await Notifications.cancelScheduledNotificationAsync(notif.identifier);
      }
    }

    // 2. Schedule new future alarms based on reminderDays
    let subStaggerOffset = 0;
    for (const p of profiles) {
      if (p.nextDueDate && p.reminderDays && p.reminderDays.length > 0) {
        const due = parseLocalDate(p.nextDueDate);

        for (const daysBefore of p.reminderDays) {
          const reminderDate = new Date(due);
          reminderDate.setDate(reminderDate.getDate() - daysBefore);
          reminderDate.setHours(9, 0, subStaggerOffset % 60, 0); // Alert at 9:00 AM staggered
          subStaggerOffset += 2;

          const now = new Date();
          if (reminderDate > now) {
            await Notifications.scheduleNotificationAsync({
              identifier: `sub-reminder-${p.id}-${daysBefore}`,
              content: {
                title: `Upcoming ${p.type === 'expense' ? 'Payment' : 'Income'}: ${p.note}`,
                body: `${formatCurrency(p.amount, settings.currency)} is due in ${daysBefore} ${daysBefore === 1 ? 'day' : 'days'}.`,
                sound: true,
                priority: Notifications.AndroidNotificationPriority.HIGH,
              },
              trigger: {
                type: Notifications.SchedulableTriggerInputTypes.DATE,
                date: reminderDate
              },
            });
          }
        }
      }
    }
  } catch (error) {
    console.log("Could not schedule exact alarms for subscriptions.", error);
  }
};

// Cancel all scheduled reminders (e.g., on data reset)
export const cancelAllScheduledReminders = async () => {
  if (Platform.OS === 'web') return;
  try {
    const scheduled = await Notifications.getAllScheduledNotificationsAsync();
    for (const notif of scheduled) {
      if (notif.identifier.startsWith('debt-reminder-') || notif.identifier.startsWith('sub-reminder-')) {
        await Notifications.cancelScheduledNotificationAsync(notif.identifier);
      }
    }
  } catch (error) {
    console.log("Could not cancel scheduled reminders.", error);
  }
};

// Persistent Notification ID
export const PERSISTENT_NOTIFICATION_ID = 'persistent-quick-add';

// Show persistent notification (Android only)
export const showPersistentNotification = async () => {
  if (Platform.OS !== 'android') return;
  try {
    WhereMoneyNotificationModule.showPersistentNotification();
    console.log("[Notification] Triggering custom persistent notification via native module...");
  } catch (err) {
    console.error("[Notification] Error calling native module:", err);
  }
};

// Cancel persistent notification
export const cancelPersistentNotification = async () => {
  if (Platform.OS !== 'android') return;
  try {
    WhereMoneyNotificationModule.clearPersistentNotification();
  } catch (err) {}
};

// Storage Helpers
export const storage = {
  get: async (key: string) => {
    try {
      const jsonValue = await AsyncStorage.getItem(key);
      return jsonValue != null ? JSON.parse(jsonValue) : null;
    } catch (e) { return null; }
  },
  set: async (key: string, value: any) => {
    try {
      const jsonValue = JSON.stringify(value);
      await AsyncStorage.setItem(key, jsonValue);
    } catch (e) { }
  }
};

export const blobToBase64 = (blob: Blob): Promise<string> => {
  return new Promise((resolve, reject) => {
    const reader = new FileReader();
    reader.onerror = reject;
    reader.onload = () => {
      resolve(reader.result as string);
    };
    reader.readAsDataURL(blob);
  });
};

export const saveReceiptImage = async (uri: string): Promise<string> => {
  try {
    // @ts-ignore
    if (FileSystem.documentDirectory && uri.startsWith(FileSystem.documentDirectory)) return uri;
    const title = uri.split('/').pop() || `receipt_${Date.now()}.jpg`;
    // @ts-ignore
    const dest = `${FileSystem.documentDirectory}${title}`;
    await FileSystem.copyAsync({ from: uri, to: dest });
    return dest;
  } catch (e) {
    console.error("Failed to save receipt", e);
    return uri;
  }
};

export const exportToCSV = async (transactions: Transaction[], categories: Category[], wallets: Wallet[] = []): Promise<boolean> => {
  try {
    if (Platform.OS === 'web') return false;

    const header = "Date,Type,Amount,Category,Note,Source Wallet,Destination Wallet,Original Currency,Original Amount,Exchange Rate\n";
    const rows = transactions.map(t => {
      const cat = categories.find(c => c.id === t.categoryId);
      const catName = cat ? cat.name : (t.type === 'transfer' ? 'Transfer' : t.categoryId);
      const safeNote = t.note ? `"${t.note.replace(/"/g, '""')}"` : "";
      const sourceWallet = wallets.find(w => w.id === t.walletId)?.name || 'Global';
      const destWallet = t.type === 'transfer' ? (wallets.find(w => w.id === t.transferWalletId)?.name || '') : '';
      return `${t.date},${t.type},${t.amount},"${catName}",${safeNote},"${sourceWallet}","${destWallet}",${t.originalCurrency || ''},${t.originalAmount || ''},${t.exchangeRate || ''}`;
    }).join("\n");

    const csvContent = header + rows;
    // @ts-ignore
    const uri = FileSystem.documentDirectory + 'transactions_export.csv';
    
    await FileSystem.writeAsStringAsync(uri, csvContent);

    if (await Sharing.isAvailableAsync()) {
      await Sharing.shareAsync(uri, { mimeType: 'text/csv', dialogTitle: 'Export Transactions' });
      return true;
    }
    return false;
  } catch (e) {
    console.error("Export failed", e);
    return false;
  }
};
export const hexToHue = (hex: string): number => {
  let r = parseInt(hex.slice(1, 3), 16) / 255;
  let g = parseInt(hex.slice(3, 5), 16) / 255;
  let b = parseInt(hex.slice(5, 7), 16) / 255;
  let max = Math.max(r, g, b), min = Math.min(r, g, b);
  let h = 0;
  if (max !== min) {
    let d = max - min;
    switch (max) {
      case r: h = (g - b) / d + (g < b ? 6 : 0); break;
      case g: h = (b - r) / d + 2; break;
      case b: h = (r - g) / d + 4; break;
    }
    h /= 6;
  }
  return h * 360;
};

export const stringToColor = (str: string, parentColor: string, allCategories: Category[]) => {
  const isDefaultOther = parentColor.toLowerCase() === '#6b7280';
  
  // Hash the string to get a predictable value between 0 and 1
  let hash = 0;
  for (let i = 0; i < str.length; i++) {
    hash = str.charCodeAt(i) + ((hash << 5) - hash);
  }
  const normalizedHash = Math.abs(hash % 1000) / 1000;

  if (!isDefaultOther) {
    // If user customized "Other" color, stay in that hue family but vary S and L
    const baseHue = hexToHue(parentColor);
    // Jitter saturation (60-90%) and lightness (40-70%)
    const s = 60 + (normalizedHash * 30);
    const l = 40 + ((normalizedHash * 1337 % 100) / 100 * 30);
    return `hsl(${baseHue}, ${s}%, ${l}%)`;
  }

  // Default case: Pick a hue that avoids other main category hues
  const otherHues = allCategories
    .filter(c => c.name !== 'Other' && c.enabled)
    .map(c => hexToHue(c.color));

  // Try to find a hue that is at least 30 degrees away from any main category
  let hue = normalizedHash * 360;
  for (let attempt = 0; attempt < 10; attempt++) {
    const tooClose = otherHues.some(h => Math.abs(h - hue) < 30 || Math.abs(h - hue) > 330);
    if (!tooClose) break;
    hue = (hue + 77) % 360; // Step through hue space
  }

  return `hsl(${hue}, 70%, 50%)`;
};
