
import {
  AlertTriangle,
  Banknote,
  Bell,
  Calendar,
  CheckCircle2,
  ChevronRight,
  Coins, // New
  CreditCard,
  LayoutGrid, PieChart,
  Plus,
  Settings,
  Target,
  User
} from 'lucide-react-native';
import React, { useEffect, useState } from 'react';
import { ActivityIndicator, Alert, Linking, Modal, Platform, ScrollView, StatusBar, StyleSheet, Text, TouchableOpacity, View } from 'react-native';
import { GestureHandlerRootView } from 'react-native-gesture-handler';
import { SafeAreaProvider, SafeAreaView } from 'react-native-safe-area-context';
import { INITIAL_CATEGORIES } from './constants';
import { generatePDFReport } from './services/ReportService';
import { Colors } from './theme'; // Added import
import { AppSettings, Asset, Category, Debt, NotificationItem, RecurrenceFrequency, RecurringProfile, ReportPeriod, SavingsGoal, TabView, Transaction, TransactionType, Wallet } from './types';
import { cancelAllScheduledReminders, cancelPersistentNotification, exportToCSV, formatCurrency, formatDateForInput, getEndOfWeek, getStartOfWeek, groupTransactionsByDate, initNotificationResponseListener, NotificationActions, parseLocalDate, requestNotificationPermissions, saveReceiptImage, scheduleExactDebtReminders, scheduleExactSubscriptionReminders, sendAlertNotification, sendQuickAddNotification, sendReminderNotification, sendSystemNotification, setNotificationResponseHandler, setupNotificationCategories, showPersistentNotification, storage } from './utils';

// Components
import { AddCategoryModal } from './components/AddCategoryModal'; // New
import { AddSavingsModal } from './components/AddSavingsModal';
import { AddTransactionModal } from './components/AddTransactionModal';
import { AssetModal } from './components/AssetModal';
import { AssetsList } from './components/AssetsList';
import { BudgetModal } from './components/BudgetModal';
import { CategorySettingsModal } from './components/CategorySettingsModal';
import { ReportCharts } from './components/Charts';
import { DayDetailModal } from './components/DayDetailModal';
import { DebtModal } from './components/DebtModal';
import { GoalModal } from './components/GoalModal';
import { HealthScoreWidget } from './components/HealthScoreWidget';
import { HelpModal } from './components/HelpModal';
import { HomeHeader } from './components/HomeHeader';
import { PayDebtModal } from './components/PayDebtModal';
import { ReportHeader } from './components/ReportHeader';
import { SearchBar } from './components/SearchBar';
import { SettingsModal } from './components/SettingsModal';
import { SmartInputModal } from './components/SmartInputModal';
import { SplitBillModal } from './components/SplitBillModal';
import { SubscriptionModal } from './components/SubscriptionModal';
import { TransactionDetailModal } from './components/TransactionDetailModal';
import { TransactionList } from './components/TransactionList';
import { WalletsList } from './components/WalletsList';
import { WalletsModal } from './components/WalletsModal';
import { OnboardingGuide } from './components/OnboardingGuide';
import { SmartParseResult } from './services/SmartParser';

// Error Boundary Component to catch crashes
class ErrorBoundary extends React.Component<any, { hasError: boolean, error: Error | null }> {
  constructor(props: any) {
    super(props);
    this.state = { hasError: false, error: null };
  }

  static getDerivedStateFromError(error: Error) {
    return { hasError: true, error };
  }

  componentDidCatch(error: Error, errorInfo: any) {
    console.error("Uncaught error:", error, errorInfo);
  }

  render() {
    if (this.state.hasError) {
      return (
        <SafeAreaView style={{ flex: 1, backgroundColor: '#121212', justifyContent: 'center', alignItems: 'center', padding: 20 }}>
          <StatusBar barStyle="light-content" backgroundColor="#121212" />
          <Text style={{ color: '#ff6b6b', fontSize: 20, fontWeight: 'bold', marginBottom: 10 }}>Something went wrong</Text>
          <Text style={{ color: '#a0a0a0', textAlign: 'center', marginBottom: 20 }}>
            {this.state.error?.message || "An unexpected error occurred."}
          </Text>
          <TouchableOpacity
            onPress={() => this.setState({ hasError: false })}
            style={{ paddingHorizontal: 20, paddingVertical: 12, backgroundColor: '#ffd700', borderRadius: 8 }}
          >
            <Text style={{ color: 'black', fontWeight: 'bold' }}>Try Again</Text>
          </TouchableOpacity>
        </SafeAreaView>
      );
    }

    return this.props.children;
  }
}

function MainApp() {
  const [isLoading, setIsLoading] = useState(true);
  const [activeTab, setActiveTab] = useState<TabView>('records');
  const [categories, setCategories] = useState<Category[]>(INITIAL_CATEGORIES);
  const [transactions, setTransactions] = useState<Transaction[]>([]);
  const [assets, setAssets] = useState<Asset[]>([]); // New
  const [wallets, setWallets] = useState<Wallet[]>([]);
  const [goals, setGoals] = useState<SavingsGoal[]>([]);
  const [debts, setDebts] = useState<Debt[]>([]);
  const [recurringProfiles, setRecurringProfiles] = useState<RecurringProfile[]>([]);
  const [notificationLog, setNotificationLog] = useState<NotificationItem[]>([]);

  const addNotification = (title: string, amount: number, type: 'debt' | 'alert' | 'success', referenceId?: string) => {
    setNotificationLog(prev => {
      const today = formatDateForInput(new Date());

      // If referenceId exists, update existing notification while preserving isRead status
      if (referenceId) {
        const existingIndex = prev.findIndex(n => n.referenceId === referenceId);
        if (existingIndex !== -1) {
          const existing = prev[existingIndex];
          
          // If already up-to-date today, skip update to avoid unnecessary re-renders
          if (existing.date === today && existing.amount === amount && existing.title === title) {
            return prev;
          }

          const updatedLog = [...prev];
          updatedLog[existingIndex] = {
            ...existing,
            title,
            amount,
            date: today,
            // Keep existing isRead status
          };
          return updatedLog;
        }
      }

      // No existing reference, add new notification
      const newNotif: NotificationItem = {
        id: Date.now().toString() + Math.random().toString().slice(2, 6),
        title,
        amount,
        date: today,
        type,
        isRead: false,
        referenceId
      };
      return [newNotif, ...prev];
    });
  };

  const markNotificationAsRead = (id: string) => {
    setNotificationLog(prev => prev.map(n => n.id === id ? { ...n, isRead: true } : n));
  };

  const markAllNotificationsAsRead = () => {
    setNotificationLog(prev => prev.map(n => ({ ...n, isRead: true })));
  };

  const removeNotificationsByReference = (referenceId: string) => {
    setNotificationLog(prev => prev.filter(n => n.referenceId !== referenceId));
  };

  // Settings State
  const [settings, setSettings] = useState<AppSettings>({
    currency: 'USD',
    enableQuickAddNotification: false,
    enablePersistentNotification: false,
    enableDebtReminders: true,
    quickAddIncludeIncome: false,
    theme: 'dark',
    enableAssetBalance: false, // New
    enableWallets: false,
    enableSystemNotifications: true,
    widgetShortcuts: [10, 50, 100],
    budgetAlertThresholds: [50, 75, 90],
    showSearchBar: true,
    hasSeenOnboarding: false,
  });

  // Theme Helpers
  const theme = settings.theme || 'dark';
  const colors = Colors[theme];

  const dynamicStyles = {
    container: { backgroundColor: colors.background },
    text: { color: colors.text },
    textSec: { color: colors.textSecondary },
    card: { backgroundColor: colors.card, borderColor: colors.border },
    navbar: { backgroundColor: colors.card, borderTopColor: colors.border },
    icon: colors.text,
    activeTab: colors.primary,
    inactiveTab: colors.textSecondary
  };

  // Modal State
  const [showAddModal, setShowAddModal] = useState(false);
  const [quickAddType, setQuickAddType] = useState<TransactionType>('expense');
  const [showBudgetModal, setShowBudgetModal] = useState(false);
  const [showGoalModal, setShowGoalModal] = useState(false);
  const [showDebtModal, setShowDebtModal] = useState(false);
  const [showSplitModal, setShowSplitModal] = useState(false);
  const [showSubModal, setShowSubModal] = useState(false);
  const [showSmartInput, setShowSmartInput] = useState(false);
  const [smartData, setSmartData] = useState<SmartParseResult | null>(null);
  const [smartMessages, setSmartMessages] = useState<{text: string, isUser: boolean}[]>([]);
  const [searchQuery, setSearchQuery] = useState('');
  const [historyFilter, setHistoryFilter] = useState<'month' | '7days' | '30days' | 'ytd'>('month');
  const [showSettingsModal, setShowSettingsModal] = useState(false);
  const [showHelpModal, setShowHelpModal] = useState(false); // New
  const [showNotifications, setShowNotifications] = useState(false);
  const [notifTab, setNotifTab] = useState<'warnings' | 'general'>('warnings');
  const [editingTransactionId, setEditingTransactionId] = useState<string | null>(null);
  const [defaultRecurring, setDefaultRecurring] = useState(false);
  const [showAddCategoryModal, setShowAddCategoryModal] = useState(false); // New
  const [showCategorySettingsModal, setShowCategorySettingsModal] = useState(false); // Category Settings
  const [editingCategory, setEditingCategory] = useState<Category | null>(null); // New for editing
  const [showWalletsModal, setShowWalletsModal] = useState(false);
  const [showOnboarding, setShowOnboarding] = useState(false);
  const [widgetAddFeedback, setWidgetAddFeedback] = useState<string | null>(null);

  // Derived state for notifications to ensure it updates when log changes
  const [editingWallet, setEditingWallet] = useState<Wallet | null>(null);
  const [editingRecurringProfile, setEditingRecurringProfile] = useState<RecurringProfile | null>(null);

  // Save Category Handler
  const handleSaveCategory = async (newCategory: Omit<Category, 'id'>) => {
    let updatedCategories;

    if (editingCategory) {
      // Update existing
      updatedCategories = categories.map(c => c.id === editingCategory.id ? { ...newCategory, id: c.id } : c);
      Alert.alert("Success", `Category "${newCategory.name}" updated.`);
    } else {
      // Add new
      const category: Category = {
        id: newCategory.name.toLowerCase().replace(/\s+/g, '_') + '_' + Date.now().toString().slice(-4),
        ...newCategory
      };
      updatedCategories = [...categories, category];
      Alert.alert("Success", `Category "${category.name}" added.`);
    }

    setCategories(updatedCategories);
    await storage.set('categories', updatedCategories);
    setEditingCategory(null);
  };

  const deleteCategory = async (id: string) => {
    // Prevent deleting default critical categories
    if (id === 'other' || id === 'salary') {
      Alert.alert("Cannot delete", "This core category cannot be deleted.");
      return;
    }
    Alert.alert(
      "Delete Category",
      "Are you sure you want to delete this category? (Transactions using it will remain but may lose their icon/color mapping).",
      [
        { text: "Cancel", style: "cancel" },
        {
          text: "Delete", style: "destructive", onPress: async () => {
            const updatedCategories = categories.filter(c => c.id !== id);
            setCategories(updatedCategories);
            await storage.set('categories', updatedCategories);
          }
        }
      ]
    );
  };

  const handleReorderCategory = async (id: string, direction: 'up' | 'down') => {
    const idx = categories.findIndex(c => c.id === id);
    if (idx < 0) return;
    const cat = categories[idx];

    // Find the next/prev category of the SAME TYPE to swap with locally
    const sameTypeCats = categories.filter(c => c.type === cat.type);
    const localIdx = sameTypeCats.findIndex(c => c.id === id);

    if (direction === 'up' && localIdx > 0) {
      const swapCat = sameTypeCats[localIdx - 1];
      const globalIdxSwap = categories.findIndex(c => c.id === swapCat.id);
      const updated = [...categories];
      updated[idx] = swapCat;
      updated[globalIdxSwap] = cat;
      setCategories(updated);
      await storage.set('categories', updated);
    } else if (direction === 'down' && localIdx < sameTypeCats.length - 1) {
      const swapCat = sameTypeCats[localIdx + 1];
      const globalIdxSwap = categories.findIndex(c => c.id === swapCat.id);
      const updated = [...categories];
      updated[idx] = swapCat;
      updated[globalIdxSwap] = cat;
      setCategories(updated);
      await storage.set('categories', updated);
    }
  };

  // Savings/Debt Modal State
  const [selectedGoal, setSelectedGoal] = useState<SavingsGoal | null>(null);
  const [selectedDebt, setSelectedDebt] = useState<Debt | null>(null);

  // Asset Modal State
  const [showAssetModal, setShowAssetModal] = useState(false);
  const [editingAsset, setEditingAsset] = useState<Asset | null>(null);

  // Calendar State
  const [isCalendarOpen, setIsCalendarOpen] = useState(false);
  const [calendarViewDate, setCalendarViewDate] = useState(new Date());
  const [selectedDate, setSelectedDate] = useState<Date | null>(null);
  const [detailDate, setDetailDate] = useState<Date | null>(null);
  const [showDayDetail, setShowDayDetail] = useState(false);
  const [viewingTransaction, setViewingTransaction] = useState<Transaction | null>(null);
  const [homeFilterDate, setHomeFilterDate] = useState(new Date());

  // Report State
  const [reportPeriod, setReportPeriod] = useState<ReportPeriod>('month');
  const [viewDate, setViewDate] = useState(new Date());
  const [reportType, setReportType] = useState<'expense' | 'income'>('expense');

  // Calculate Next Due Date Helper
  const calculateNextDate = (dateStr: string, freq: RecurrenceFrequency): string => {
    const d = parseLocalDate(dateStr);
    switch (freq) {
      case 'daily': d.setDate(d.getDate() + 1); break;
      case 'weekly': d.setDate(d.getDate() + 7); break;
      case 'monthly': d.setMonth(d.getMonth() + 1); break;
      case 'yearly': d.setFullYear(d.getFullYear() + 1); break;
    }
    return formatDateForInput(d);
  };

  // Check Recurring Transactions on Load
  useEffect(() => {
    if (isLoading || recurringProfiles.length === 0) return;

    const today = new Date();
    today.setHours(0, 0, 0, 0);

    let newTransactions: Transaction[] = [];
    let updatedProfiles = [...recurringProfiles];
    let changed = false;

    updatedProfiles = updatedProfiles.map(p => {
      let due = parseLocalDate(p.nextDueDate);
      
      while (due <= today) {
        // Generate Transaction
        const newTrans: Transaction = {
          id: Date.now().toString() + Math.random().toString().slice(2, 6),
          amount: p.amount,
          type: p.type,
          categoryId: p.categoryId,
          date: formatDateForInput(due),
          note: p.note + ' (Recurring)',
          recurringId: p.id
        };
        newTransactions.push(newTrans);

        // Update Profile
        p.lastGenerated = formatDateForInput(due);
        p.nextDueDate = calculateNextDate(formatDateForInput(due), p.frequency);
        due = parseLocalDate(p.nextDueDate);
        changed = true;

        // Notify
        addNotification(`Recurring ${p.type === 'income' ? 'credit' : 'charge'}: ${p.note}`, p.amount, 'success');
      }
      return p;
    });

    if (changed) {
      // Build a descriptive message for the toast
      let toastMsg = '';
      if (newTransactions.length === 1) {
          const t = newTransactions[0];
          // Use the note (stripping the " (Recurring)" part for the toast if present)
          const name = t.note.replace(' (Recurring)', '');
          toastMsg = `Recurring Charge: ${name} ${formatCurrency(t.amount, settings.currency)}`;
      } else {
          // If multiple, list them or summarize if too many
          const items = newTransactions.slice(0, 2).map(t => `${t.note.replace(' (Recurring)', '')} ${formatCurrency(t.amount, settings.currency)}`).join(', ');
          toastMsg = `Recurring Charges: ${items}${newTransactions.length > 2 ? '...' : ''}`;
      }

      setTransactions(prev => [...newTransactions, ...prev]);
      setRecurringProfiles(updatedProfiles);

      // In-app toast only — no system notification for recurring confirmations
      setWidgetAddFeedback(toastMsg);
      setTimeout(() => setWidgetAddFeedback(null), 4000);
    }
  }, [isLoading]);

  // Load Data
  useEffect(() => {
    const load = async () => {
      try {
        const [c, t, g, d, s, n, r, a, w] = await Promise.all([
          storage.get('categories'),
          storage.get('transactions'),
          storage.get('goals'),
          storage.get('debts'),
          storage.get('settings'),
          storage.get('notificationLog'),
          storage.get('recurringProfiles'),
          storage.get('assets'),
          storage.get('wallets')
        ]);

        const initialCatSet = new Set(INITIAL_CATEGORIES.map(cat => cat.id));
        if (c) {
          // Filter out unused old defaults but keep user generated categories (ending with _xxxx)
          const pruned = c.filter((cat: Category) => initialCatSet.has(cat.id) || /_[0-9]{4}$/.test(cat.id));
          // Ensure all currently active INITIAL_CATEGORIES are present
          const existingIds = new Set(pruned.map((cat: Category) => cat.id));
          const missing = INITIAL_CATEGORIES.filter(cat => !existingIds.has(cat.id));
          const finalCats = [...pruned, ...missing];
          setCategories(finalCats);
          if (finalCats.length !== c.length) {
            storage.set('categories', finalCats); // save migration
          }
        } else {
          setCategories(INITIAL_CATEGORIES);
        }
        if (t) setTransactions(t);
        if (g) setGoals(g);
        if (d) setDebts(d);
        if (s) {
          s.enableWallets = s.enableWallets || false;
          s.budgetAlertThresholds = s.budgetAlertThresholds || [50, 75, 90];
          s.hasSeenOnboarding = s.hasSeenOnboarding !== undefined ? s.hasSeenOnboarding : false;
          setSettings(s);
          if (!s.hasSeenOnboarding) setShowOnboarding(true);
        }
        if (n) setNotificationLog(n);
        if (r) setRecurringProfiles(r);
        if (a) setAssets(a);
        if (w) setWallets(w);
      } catch (e) {
        console.error("Failed to load data", e);
      } finally {
        setIsLoading(false);
      }
    };
    load();
  }, []);

  // Request Notification Permissions & Setup on mount
  useEffect(() => {
    requestNotificationPermissions();
    setupNotificationCategories();
    const sub = initNotificationResponseListener();
    return () => {
      if (sub && typeof sub.remove === 'function') {
        sub.remove();
      }
    };
  }, []);

  // Persistent Notification Management (Reliable Cold Start)
  useEffect(() => {
    if (isLoading) return; // Wait for storage data

    // Logic Fix: Ensure permissions are granted and the system is ready
    const triggerNotification = async () => {
      if (Platform.OS === 'android') {
        const hasPermission = await requestNotificationPermissions();
        if (hasPermission && settings.enablePersistentNotification) {
          // Extra buffer to ensure channel is initialized in utils
          setTimeout(() => showPersistentNotification(), 500);
        } else if (!settings.enablePersistentNotification) {
          cancelPersistentNotification();
        }
      }
    };

    const timer = setTimeout(triggerNotification, 1500);
    return () => clearTimeout(timer);
  }, [isLoading, settings.enablePersistentNotification]);

  // Handle Notification Actions
  useEffect(() => {
    // We set the handler here to access state functions like setShowAddModal
    setNotificationResponseHandler((actionId: string, data: any) => {
      console.log("Notification Action:", actionId, data);

      // If persistent notification is enabled, re-trigger it after a short delay.
      // Android dismisses sticky notifications on action tap, so we re-post after the OS finishes.
      if (settings.enablePersistentNotification) {
        setTimeout(() => showPersistentNotification(), 500);
      }

      switch (actionId) {
        case 'HOME':
          setActiveTab('records');
          break;
        case NotificationActions.ADD_EXPENSE:
          // Removed textInput, so we just open the modal
          setQuickAddType('expense');
          setShowAddModal(true);
          setEditingTransactionId(null);
          setActiveTab('records');
          break;
        case NotificationActions.ADD_INCOME:
          setQuickAddType('income');
          setShowAddModal(true);
          setEditingTransactionId(null);
          setActiveTab('records');
          break;
        case NotificationActions.VIEW_REPORTS:
          setActiveTab('charts');
          break;
        case 'TAP':
          // Handle preset quick-save tap on mobile
          if (data?.action === 'PRESET_SAVE' && data?.amount && data?.type) {
            const defaultId = data.type === 'expense' ? settings.defaultExpenseCategoryId : settings.defaultIncomeCategoryId;
            const targetCatId = defaultId || (categories.find(c => c.type === data.type && c.enabled)?.id || 'other');
            const newTransaction = {
              id: Date.now().toString(),
              amount: data.amount,
              type: data.type,
              categoryId: targetCatId,
              date: formatDateForInput(new Date()),
              note: 'Quick Preset'
            };
            setTransactions(prev => [newTransaction, ...prev]);
            // In-app toast only — no system notification for quick saves
            setWidgetAddFeedback('Quick transaction saved!');
            setTimeout(() => setWidgetAddFeedback(null), 3000);
          }
          break;
      }
    });
  }, [settings.enablePersistentNotification, categories]);

  // Deep Link Handling (for Widget)
  useEffect(() => {
    const handleDeepLink = (event: { url: string }) => {
      const url = event.url;
      console.log("Deep Link received:", url);

      // Extract action and params using a more robust query string parser
      const queryString = url.includes('?') ? url.split('?')[1] : '';
      const params = new URLSearchParams(queryString);
      const action = params.get('action') || (url.includes('quick-save') ? 'quick-save' : '');

      // 1. Quick Save Handler (Direct from Widget)
      if (action === 'quick-save' || url.includes('quick-save')) {
        const amount = parseFloat(params.get('amount') || '0');
        const type = (params.get('type') as TransactionType) || 'expense';

        if (amount > 0) {
          // Use default settings if available, otherwise fallback to first match
          const defaultId = type === 'expense' ? settings.defaultExpenseCategoryId : settings.defaultIncomeCategoryId;
          const targetCatId = defaultId || (categories.find(c => c.type === type && c.enabled)?.id || 'other');

          const categoryName = categories.find(c => c.id === targetCatId)?.name || 'Category';
          const newTransaction: Transaction = {
            id: Date.now().toString(),
            amount,
            type,
            categoryId: targetCatId,
            date: formatDateForInput(new Date()),
            note: 'Quick Save (Widget)'
          };
          setTransactions(prev => [newTransaction, ...prev]);
          if (settings.enableSystemNotifications) {
            setWidgetAddFeedback(`${formatCurrency(amount, settings.currency)} added to ${categoryName}`);
            setTimeout(() => setWidgetAddFeedback(null), 3000);
          }
          return; // Exit early
        }
      }

      // 2. Open Modal Handlers
      if (action === 'add-income' || url.includes('add-income')) {
        setQuickAddType('income');
        setShowAddModal(true);
        setEditingTransactionId(null);
        setActiveTab('records');
      } else if (action === 'add-expense' || url.includes('add-expense')) {
        setQuickAddType('expense');
        setShowAddModal(true);
        setEditingTransactionId(null);
        setActiveTab('records');
      }
    };

    // 1. Listen for incoming links while app is foreground/background
    const subscription = Linking.addEventListener('url', handleDeepLink);

    // 2. Check for initial link if app was closed
    Linking.getInitialURL().then((url: string | null) => {
      if (url) handleDeepLink({ url });
    });

    return () => {
      if (subscription && typeof subscription.remove === 'function') {
        subscription.remove();
      }
    };
  }, [categories, settings]); // Dependencies added for quick-save logic

  // Save Data
  useEffect(() => { if (!isLoading) storage.set('categories', categories); }, [categories, isLoading]);
  useEffect(() => { if (!isLoading) storage.set('transactions', transactions); }, [transactions, isLoading]);
  useEffect(() => { if (!isLoading) storage.set('goals', goals); }, [goals, isLoading]);
  useEffect(() => { if (!isLoading) storage.set('debts', debts); }, [debts, isLoading]);
  useEffect(() => { if (!isLoading) storage.set('assets', assets); }, [assets, isLoading]); // New
  useEffect(() => { if (!isLoading) storage.set('wallets', wallets); }, [wallets, isLoading]);
  useEffect(() => { if (!isLoading) storage.set('settings', settings); }, [settings, isLoading]);
  useEffect(() => { if (!isLoading) storage.set('notificationLog', notificationLog); }, [notificationLog, isLoading]);
  useEffect(() => { if (!isLoading) storage.set('recurringProfiles', recurringProfiles); }, [recurringProfiles, isLoading]);

  // Schedule exact alarms for upcoming debts in the background
  useEffect(() => {
    if (!isLoading) {
      scheduleExactDebtReminders(debts, settings);
    }
  }, [debts, settings.enableDebtReminders, settings.currency, isLoading]);

  // Schedule exact alarms for subscriptions in the background
  useEffect(() => {
    if (!isLoading) {
      scheduleExactSubscriptionReminders(recurringProfiles, settings);
    }
  }, [recurringProfiles, settings.currency, isLoading]);

  const resetData = () => {
    setTransactions([]);
    setGoals([]);
    setDebts([]);
    setNotificationLog([]);
    setCategories(INITIAL_CATEGORIES);
    setRecurringProfiles([]);
    cancelAllScheduledReminders(); // Clear orphaned scheduled notifications
    cancelPersistentNotification();
    setShowSettingsModal(false);
  };

  // --- Transactions ---
  const saveTransaction = async (data: any) => {
    // Process attachment
    if (data.receiptUri) {
      data.receiptUri = await saveReceiptImage(data.receiptUri);
    }

    if (editingTransactionId) {
      setTransactions(prev => prev.map(t =>
        t.id === editingTransactionId ? { ...t, ...data } : t
      ));
      setEditingTransactionId(null);
    } else if (editingRecurringProfile) {
      setRecurringProfiles(prev => prev.map(p =>
        p.id === editingRecurringProfile.id ? { 
          ...p,
          frequency: data.frequency || p.frequency,
          amount: data.amount as number,
          type: data.type as TransactionType,
          categoryId: data.categoryId as string,
          note: data.note || p.note,
          reminderDays: data.reminderDays || p.reminderDays,
          nextDueDate: data.date || p.nextDueDate 
        } : p
      ));
      setEditingRecurringProfile(null);
    } else {
      const newTransaction = {
        id: Date.now().toString(),
        ...data
      };
      setTransactions(prev => [newTransaction, ...prev]);

      // Handle Recurring Creation
      if (data.frequency) {
        const profile: RecurringProfile = {
          id: Date.now().toString() + '-rec',
          frequency: data.frequency,
          lastGenerated: data.date,
          nextDueDate: calculateNextDate(data.date, data.frequency),
          amount: data.amount,
          type: data.type,
          categoryId: data.categoryId,
          note: data.note || 'Recurring Item',
          reminderDays: data.reminderDays
        };
        setRecurringProfiles(prev => [...prev, profile]);
        setTimeout(() => {
          Alert.alert("Recurring Transaction Set", `This transaction will repeat ${data.frequency}.`);
        }, 500);
      }
    }
    return true;
  };

  const deleteTransaction = (id: string) => {
    setTransactions(prev => prev.filter(t => t.id !== id));
  };

  // --- Budgets ---
  const handleBulkUpdateBudgets = (budgets: Record<string, number>) => {
    setCategories(prev => prev.map(c => 
      budgets[c.id] !== undefined ? { ...c, budget: budgets[c.id] } : c
    ));
  };

  // --- Goals ---
  const addGoal = (name: string, target: string, targetDate?: string) => {
    const newGoal: SavingsGoal = {
      id: Date.now().toString(),
      name,
      targetAmount: parseFloat(target) || 0,
      currentAmount: 0,
      color: '#4ecdc4',
      icon: 'Target',
      targetDate
    };
    setGoals(prev => [...prev, newGoal]);
  };

  const updateGoalAmount = (id: string, amountToAdd: number, syncWallet?: boolean) => {
    const goal = goals.find(g => g.id === id);
    if (!goal) return;

    if (syncWallet) {
      saveTransaction({
        amount: amountToAdd,
        date: new Date().toISOString().split('T')[0],
        type: 'expense',
        categoryId: 'system_goal_deposit', // Special sync indicator
        note: `Saved for ${goal.name}`,
        walletId: undefined // Let saveTransaction choose default if needed
      });
    }

    const newAmount = goal.currentAmount + amountToAdd;

    // Auto-delete if reached
    if (newAmount >= goal.targetAmount) {
      const msg = `You reached your savings goal: ${goal.name}.`;
      addNotification(`Goal Reached: ${goal.name}`, goal.targetAmount, 'success');
      if (settings.enableSystemNotifications) {
        sendSystemNotification('Goal Reached!', msg, { onClick: () => setActiveTab('me') });
      }
      Alert.alert("Congratulations!", `${msg} It has been moved to history.`);
      setGoals(prev => prev.filter(g => g.id !== id));
      removeNotificationsByReference(`goal-${id}`); // Potential future use
      setSelectedGoal(null);
    } else {
      setGoals(prev => prev.map(g => g.id === id ? { ...g, currentAmount: newAmount } : g));
    }
  };

  const deleteGoal = (id: string) => {
    Alert.alert("Delete Goal", "Are you sure?", [
      { text: "Cancel", style: "cancel" },
      { text: "Delete", style: "destructive", onPress: () => {
        setGoals(prev => prev.filter(g => g.id !== id));
        removeNotificationsByReference(`goal-${id}`);
      }}
    ]);
  };

  const deleteRecurringProfile = (id: string) => {
    Alert.alert(
      "Remove Subscription?",
      "This will stop future auto-transactions. Past transactions remain.",
      [
        { text: "Cancel", style: "cancel" },
        {
          text: "Delete", style: "destructive", onPress: () => {
            setRecurringProfiles(prev => prev.filter(p => p.id !== id));
          }
        }
      ]
    );
  };

  // --- Debts ---
  const addDebt = (person: string, amount: string, type: 'owes_me' | 'i_owe', date?: string) => {
    const newDebt: Debt = {
      id: Date.now().toString(),
      person,
      amount: parseFloat(amount) || 0,
      paidAmount: 0,
      type,
      dueDate: date,
      completed: false,
      reminderEnabled: true
    };
    setDebts(prev => [...prev, newDebt]);
  };

  const repayDebt = (id: string, amount: number, syncWallet?: boolean) => {
    const debt = debts.find(d => d.id === id);
    if (!debt) return;

    if (syncWallet) {
      saveTransaction({
        amount: amount,
        date: new Date().toISOString().split('T')[0],
        type: debt.type === 'owes_me' ? 'income' : 'expense',
        categoryId: 'system_debt_balance', // Special sync indicator
        note: `Debt ${debt.type === 'owes_me' ? 'received from' : 'paid to'} ${debt.person}`,
        walletId: undefined
      });
    }

    const newPaid = (debt.paidAmount || 0) + amount;

    // Auto-delete if fully paid
    if (newPaid >= debt.amount) {
      const typeLabel = debt.type === 'owes_me' ? 'Received from' : 'Paid to';
      const msg = `Record with ${debt.person} completed and removed.`;
      addNotification(`Debt Settled: ${typeLabel} ${debt.person}`, debt.amount, 'success');
      if (settings.enableSystemNotifications) {
        sendSystemNotification('Debt Settled', msg, { onClick: () => setActiveTab('me') });
      }
      Alert.alert("Debt Settled", msg);
      setDebts(prev => prev.filter(d => d.id !== id));
      removeNotificationsByReference(`debt-alert-${id}`);
      setSelectedDebt(null);
    } else {
      setDebts(prev => prev.map(d => d.id === id ? { ...d, paidAmount: newPaid } : d));
    }
  };

  const forceCompleteDebt = (id: string) => {
    const debt = debts.find(d => d.id === id);
    if (debt) {
      addNotification(`Debt Marked Complete: ${debt.person}`, debt.amount, 'success');
      removeNotificationsByReference(`debt-alert-${id}`);
      setDebts(prev => prev.filter(d => d.id !== id));
    }
    setSelectedDebt(null);
  };

  const deleteDebt = (id: string) => {
    Alert.alert("Delete Debt", "Are you sure?", [
      { text: "Cancel", style: "cancel" },
      { text: "Delete", style: "destructive", onPress: () => {
        setDebts(prev => prev.filter(d => d.id !== id));
        removeNotificationsByReference(`debt-alert-${id}`);
      }}
    ]);
  };

  const editDebt = (id: string, updates: { amount?: number; dueDate?: string; reminderEnabled?: boolean }) => {
    const updatedDebts = debts.map(d => {
      if (d.id !== id) return d;
      return {
        ...d,
        amount: updates.amount !== undefined ? updates.amount : d.amount,
        dueDate: updates.dueDate !== undefined ? updates.dueDate : d.dueDate,
        reminderEnabled: updates.reminderEnabled !== undefined ? updates.reminderEnabled : d.reminderEnabled,
      };
    });
    setDebts(updatedDebts);

    // Only close modal if amount/date changed (not just toggling reminder)
    const onlyReminderChanged = updates.amount === undefined && updates.dueDate === undefined && updates.reminderEnabled !== undefined;
    if (onlyReminderChanged) {
      // Update selectedDebt in-place so the Switch reflects the new state
      setSelectedDebt(updatedDebts.find(d => d.id === id) || null);
    } else {
      setSelectedDebt(null);
    }
  };

  // --- Assets ---
  const handleSaveAsset = (assetData: Omit<Asset, 'id' | 'lastUpdated'>) => {
    if (editingAsset) {
      setAssets(prev => prev.map(a => a.id === editingAsset.id ? {
        ...a,
        ...assetData,
        lastUpdated: new Date().toISOString()
      } : a));
      setEditingAsset(null);
    } else {
      const newAsset: Asset = {
        id: Date.now().toString(),
        ...assetData,
        currency: settings.currency,
        lastUpdated: new Date().toISOString()
      };
      setAssets(prev => [...prev, newAsset]);
    }
    setShowAssetModal(false);
  };

  const handleDeleteAsset = (id: string) => {
    Alert.alert("Delete Asset", "Are you sure you want to remove this asset?", [
      { text: "Cancel", style: "cancel" },
      { text: "Delete", style: "destructive", onPress: () => setAssets(prev => prev.filter(a => a.id !== id)) }
    ]);
  };

  // --- Wallets ---
  const handleSaveWallet = (walletData: Omit<Wallet, 'id' | 'balance'>) => {
    if (editingWallet) {
      setWallets(prev => prev.map(w => w.id === editingWallet.id ? { ...w, ...walletData, balance: w.balance } : w));
    } else {
      setWallets(prev => [...prev, { id: Date.now().toString(), ...walletData, balance: 0 }]);
    }
    setShowWalletsModal(false);
  };

  // --- Calendar Logic ---
  const handleDayClick = (date: Date) => {
    setDetailDate(date);
    setShowDayDetail(true);
  };

  // --- Filtering Logic (Moved up for Linked Stats) ---
  const excludedWalletIds = wallets.filter(w => w.excludeFromTotal).map(w => w.id);
  const baseTransactions = settings.enableWallets 
    ? transactions.filter(t => !t.walletId || !excludedWalletIds.includes(t.walletId))
    : transactions;

  let displayedTransactions = baseTransactions;

  // Date Filter
  if (selectedDate) {
    const selStr = formatDateForInput(selectedDate);
    displayedTransactions = baseTransactions.filter(t => t.date === selStr);
  } else {
    displayedTransactions = baseTransactions.filter(t => {
      const tDate = parseLocalDate(t.date);
      const now = new Date();
      now.setHours(0, 0, 0, 0);

      if (historyFilter === '7days') {
        const past = new Date(now);
        past.setDate(past.getDate() - 7);
        return tDate >= past && tDate <= now;
      } else if (historyFilter === '30days') {
        const past = new Date(now);
        past.setDate(past.getDate() - 30);
        return tDate >= past && tDate <= now;
      } else if (historyFilter === 'ytd') {
        return tDate.getFullYear() === now.getFullYear() && tDate <= now;
      } else {
        // 'month' fallback
        return tDate.getMonth() === homeFilterDate.getMonth() && tDate.getFullYear() === homeFilterDate.getFullYear();
      }
    });
  }

  // Search Filter
  if (searchQuery.trim()) {
    const lower = searchQuery.toLowerCase();
    displayedTransactions = displayedTransactions.filter(t =>
      (t.note && t.note.toLowerCase().includes(lower)) ||
      categories.find(c => c.id === t.categoryId)?.name.toLowerCase().includes(lower) ||
      t.amount.toString().includes(lower)
    );
  }

  // --- Stats (Linked to Filtered View) ---
  // If a filter is active, these stats reflect the filtered view.
  // If no filter, they reflect Global/All-Time.
  const inc = displayedTransactions.filter(t => t.type === 'income').reduce((acc, t) => acc + t.amount, 0);
  const exp = displayedTransactions.filter(t => t.type === 'expense').reduce((acc, t) => acc + t.amount, 0);
  const totalIncome = inc;
  const totalExpense = exp;
  const assetTotal = settings.enableAssetBalance ? assets.reduce((sum, a) => sum + a.amount, 0) : 0;

  // Wallet Balances
  const computedWallets = wallets.map(w => {
    let bal = 0;
    transactions.forEach(t => {
      if (t.walletId === w.id) {
        if (t.type === 'income') bal += t.amount;
        else if (t.type === 'expense') bal -= t.amount;
        else if (t.type === 'transfer') bal -= t.amount;
      }
      if (t.type === 'transfer' && t.transferWalletId === w.id) {
        bal += t.amount;
      }
    });
    return { ...w, balance: bal };
  });

  // Include transactions without a wallet ("General")
  const generalBalance = settings.enableWallets
    ? transactions.filter(t => !t.walletId).reduce((sum, t) => {
        if (t.type === 'income') return sum + t.amount;
        if (t.type === 'expense') return sum - t.amount;
        return sum;
      }, 0)
    : 0;

  const walletsTotal = settings.enableWallets
    ? computedWallets.filter(w => !w.excludeFromTotal).reduce((sum, w) => sum + w.balance, 0) + generalBalance
    : transactions.filter(t => t.type === 'income').reduce((s, t) => s + t.amount, 0)
      - transactions.filter(t => t.type === 'expense').reduce((s, t) => s + t.amount, 0);

  const balance = walletsTotal + assetTotal;

  // --- Notifications Sync Effect (Daily & On Data Change) ---
  useEffect(() => {
    if (isLoading) return;
    const now = new Date();
    const today = formatDateForInput(now);
    
    // 1. Monthly Deficit Sync
    const actualCurrentMonthExp = transactions
      .filter(t => {
        const tDate = parseLocalDate(t.date);
        return t.type === 'expense' && tDate.getMonth() === now.getMonth() && tDate.getFullYear() === now.getFullYear();
      })
      .reduce((sum, t) => sum + t.amount, 0);

    const actualCurrentMonthInc = transactions
      .filter(t => {
        const tDate = parseLocalDate(t.date);
        return t.type === 'income' && tDate.getMonth() === now.getMonth() && tDate.getFullYear() === now.getFullYear();
      })
      .reduce((sum, t) => sum + t.amount, 0);

    const deficitId = `deficit-${now.getMonth()}-${now.getFullYear()}`;
    if (actualCurrentMonthExp > actualCurrentMonthInc && actualCurrentMonthInc > 0) {
      addNotification(`Spending Alert: Budget Deficit`, actualCurrentMonthExp - actualCurrentMonthInc, 'alert', deficitId);
    } else {
      removeNotificationsByReference(deficitId);
    }

    // 2. Category Budget Sync
    categories.forEach(c => {
      const spent = transactions
        .filter(t => {
          const tDate = parseLocalDate(t.date);
          return t.categoryId === c.id && t.type === 'expense' && tDate.getMonth() === now.getMonth() && tDate.getFullYear() === now.getFullYear();
        })
        .reduce((sum, t) => sum + t.amount, 0);

      const budgetId = `budget-${c.id}-${now.getMonth()}-${now.getFullYear()}`;
      if (c.budget && c.budget > 0 && spent > c.budget) {
        addNotification(`Budget Exceeded: ${c.name}`, spent - c.budget, 'alert', budgetId);
      } else {
        removeNotificationsByReference(budgetId);
      }
    });

    // 3. Debt Due Today / Overdue Sync
    debts.forEach(d => {
      if (d.dueDate && !d.completed) {
        const due = parseLocalDate(d.dueDate);
        const diffTime = due.getTime() - now.getTime();
        const diffDays = Math.ceil(diffTime / (1000 * 60 * 60 * 24));
        const refId = `debt-alert-${d.id}`;

        if (diffDays <= 0 || diffDays === 1) {
          const isOwesMe = d.type === 'owes_me';
          let title = '';
          if (diffDays === 0) {
            title = isOwesMe ? `Collect from ${d.person} today` : `Pay ${d.person} today`;
          } else if (diffDays === 1) {
            title = isOwesMe ? `Collect from ${d.person} tomorrow` : `Pay ${d.person} tomorrow`;
          } else {
            title = isOwesMe ? `Overdue: ${d.person} (${Math.abs(diffDays)}d)` : `Overdue: Pay ${d.person} (${Math.abs(diffDays)}d)`;
          }
          
          addNotification(title, d.amount - (d.paidAmount || 0), 'debt', refId);
        } else {
          // If not due anymore (maybe date changed), remove the alert
          removeNotificationsByReference(refId);
        }
      } else if (d.completed) {
        removeNotificationsByReference(`debt-alert-${d.id}`);
      }
    });
  }, [isLoading, transactions.length, debts.length, categories, homeFilterDate.getMonth()]);
  // 3b. Push notification alerts for budget (runs once per data change, NOT during render)
  useEffect(() => {
    if (isLoading) return;
    const now2 = new Date();

    categories.filter(c => c.budget && c.budget > 0).forEach(c => {
      const spent = transactions
        .filter(t => {
          const tDate = parseLocalDate(t.date);
          return t.categoryId === c.id &&
            t.type === 'expense' &&
            tDate.getMonth() === now2.getMonth() &&
            tDate.getFullYear() === now2.getFullYear();
        })
        .reduce((sum, t) => sum + t.amount, 0);

      const percentage = (spent / c.budget!) * 100;

      if (spent > c.budget!) {
        // Trigger daily budget alert
        const alertKey = `budget-alert-${c.id}-${formatDateForInput(now2)}`;
        storage.get(alertKey).then(isSent => {
          if (!isSent) {
            // In-app toast only
            setWidgetAddFeedback(`⚠️ Budget exceeded: ${c.name}`);
            setTimeout(() => setWidgetAddFeedback(null), 4000);
            storage.set(alertKey, true);
          }
        });
      }

      // Smart Alerts based on percentages
      if (settings.budgetAlertThresholds && settings.budgetAlertThresholds.length > 0) {
        const thresholds = [...settings.budgetAlertThresholds].sort((a, b) => b - a);
        const reachedThreshold = thresholds.find(t => percentage >= t && percentage < 100);

        if (reachedThreshold) {
          const monthKey = `${now2.getFullYear()}-${now2.getMonth()}`;
          const thresholdAlertKey = `smart-budget-${c.id}-${monthKey}-${reachedThreshold}`;

          storage.get(thresholdAlertKey).then(isSent => {
            if (!isSent) {
              // In-app toast only
              setWidgetAddFeedback(`⚠️ ${c.name}: ${Math.round(percentage)}% of budget used`);
              setTimeout(() => setWidgetAddFeedback(null), 4000);
              storage.set(thresholdAlertKey, true);
            }
          });
        }
      }
    });
  }, [isLoading, transactions, categories, settings.currency, settings.budgetAlertThresholds]);

  // 4. Monthly Summary (Congratulations) - Check on Load/Change
  useEffect(() => {
    const checkMonthlySummary = async () => {
      const lastMonth = new Date();
      lastMonth.setMonth(lastMonth.getMonth() - 1);
      const lastMonthKey = `summary-sent-${lastMonth.getFullYear()}-${lastMonth.getMonth()}`;

      const isSent = await storage.get(lastMonthKey);
      if (isSent) return;

      // Calculate Last Month's Data
      const lmInc = transactions
        .filter(t => {
          const d = parseLocalDate(t.date);
          return t.type === 'income' && d.getMonth() === lastMonth.getMonth() && d.getFullYear() === lastMonth.getFullYear();
        })
        .reduce((sum, t) => sum + t.amount, 0);

      const lmExp = transactions
        .filter(t => {
          const d = parseLocalDate(t.date);
          return t.type === 'expense' && d.getMonth() === lastMonth.getMonth() && d.getFullYear() === lastMonth.getFullYear();
        })
        .reduce((sum, t) => sum + t.amount, 0);

      if (lmInc > lmExp) {
        const saved = lmInc - lmExp;
        const msg = `Congratulations! You saved ${formatCurrency(saved, settings.currency)} last month. Keep it up!`;

        // Send Notification
        if (settings.enableSystemNotifications) {
          sendSystemNotification('Monthly Savings', msg);
        }
        Alert.alert("🎉 Monthly Summary", msg);

        // Add to log
        addNotification(`Saved in ${lastMonth.toLocaleDateString('default', { month: 'long' })}`, saved, 'success');
      }

      // Mark as sent
      storage.set(lastMonthKey, true);
    };

    if (!isLoading && transactions.length > 0) {
      checkMonthlySummary();
    }
  }, [isLoading, transactions, settings.currency]);

  // Debt Due Date Reminders (Check daily — only for debts due TODAY or overdue)
  // Future debts (1-3 days out) are covered by scheduleExactDebtReminders to avoid duplicates.
  useEffect(() => {
    const checkDebts = async () => {
      const today = formatDateForInput(new Date());
      const checkedKey = `debt-checked-${today}`;
      const isChecked = await storage.get(checkedKey);

      if (!isChecked) {
        debts.forEach(d => {
          if (d.dueDate && !d.completed && (d.reminderEnabled !== false)) {
            const due = parseLocalDate(d.dueDate);
            const now = new Date();
            const diffTime = due.getTime() - now.getTime();
            const diffDays = Math.ceil(diffTime / (1000 * 60 * 60 * 24));

            // Only notify for debts due TODAY (diffDays === 0) or overdue (diffDays < 0)
            // Future debts (1-3 days) are handled by exact scheduled alarms
            if (diffDays <= 0) {
              if (settings.enableDebtReminders) {
                const isOwesMe = d.type === 'owes_me';
                const title = diffDays === 0
                  ? (isOwesMe ? `💰 Collect from ${d.person} today` : `💸 Pay ${d.person} today`)
                  : (isOwesMe ? `💰 Overdue: Collect from ${d.person}` : `💸 Overdue: Pay ${d.person}`);
                const body = isOwesMe
                  ? `${d.person} owes you ${formatCurrency(d.amount, settings.currency)}${diffDays < 0 ? ' — ' + Math.abs(diffDays) + ' days overdue' : ''}`
                  : `You owe ${d.person} ${formatCurrency(d.amount, settings.currency)}${diffDays < 0 ? ' — ' + Math.abs(diffDays) + ' days overdue' : ''}`;
                sendReminderNotification(title, body);
              }
            }
          }
        });
        storage.set(checkedKey, true);
      }
    };
    if (debts.length > 0) checkDebts();
  }, [debts, settings.enableDebtReminders, settings.currency]);




  const notifications = notificationLog;

  // Filter Data for Reports (Manual Calculation)
  // Respect Wallet Exclusions in Reports
  const filteredReportData = baseTransactions.filter(t => {
    const tDate = parseLocalDate(t.date);
    if (reportPeriod === 'year') {
      return tDate.getFullYear() === viewDate.getFullYear();
    } else if (reportPeriod === 'month') {
      return tDate.getFullYear() === viewDate.getFullYear() && tDate.getMonth() === viewDate.getMonth();
    } else {
      const start = getStartOfWeek(viewDate);
      const end = getEndOfWeek(viewDate);
      start.setHours(0, 0, 0, 0);
      end.setHours(23, 59, 59, 999);
      const tTime = tDate.getTime();
      return tTime >= start.getTime() && tTime <= end.getTime();
    }
  });

  const groupedTransactions = groupTransactionsByDate(displayedTransactions);

  if (isLoading) {
    return (
      <View style={[styles.container, styles.centerView]}>
        <ActivityIndicator size="large" color="#ffd700" />
      </View>
    );
  }

  // --- Quick Add Handlers ---
  const handleQuickAdd = (type: TransactionType) => {
    setQuickAddType(type);
    setEditingTransactionId(null);
    setShowAddModal(true);
  };

  const handleSendShortcut = (type: TransactionType) => {
    const body = "Tap to open and record.";
    sendQuickAddNotification(
      `Add New ${type === 'income' ? 'Income' : 'Expense'}`,
      body
    );
  };

  // Background Add Handler (doesn't open modal, just saves)
  const handleSendPreset = (amount: number, type: TransactionType) => {
    const defaultCat = categories.find(c => c.type === type && c.enabled)?.id || 'other';

    sendSystemNotification(
      `Log ${type} of ${amount}`,
      "Tap here to save this transaction immediately.",
      {
        data: { action: 'PRESET_SAVE', amount, type, categoryId: defaultCat },
        onClick: () => {
          // Web fallback: Immediate Save without modal
          const newTransaction = {
            id: Date.now().toString(),
            amount: amount,
            type: type,
            categoryId: defaultCat,
            date: formatDateForInput(new Date()),
            note: 'Quick Preset'
          };
          setTransactions(prev => [newTransaction, ...prev]);
          if (settings.enableSystemNotifications) {
            sendSystemNotification("Saved!", "Transaction recorded successfully.", { focusWindow: false });
          }
        },
        focusWindow: false
      }
    );
  };

  const handleSaveSplitShare = (amount: number, note: string, createDebt?: boolean, debtors?: string[]) => {
    saveTransaction({
      amount,
      type: 'expense',
      categoryId: 'shopping',
      date: formatDateForInput(new Date()),
      note: note
    });

    let message = "Your share has been saved as an expense.";

    if (createDebt && debtors && debtors.length > 0) {
      debtors.forEach(person => {
          addDebt(person, amount.toString(), 'owes_me', '');
      });
      if (debtors.length === 1) {
          message += `\n\nA debt of ${formatCurrency(amount, settings.currency)} to collect from ${debtors[0]} was added.`;
      } else {
          message += `\n\n${debtors.length} separate debts of ${formatCurrency(amount, settings.currency)} were added.`;
      }
    }

    Alert.alert("Success", message);
  };

  const handleSmartProcess = (result: SmartParseResult, rawText: string) => {
    // 1. Add user message to UI immediately
    setSmartMessages(prev => [...prev, { text: rawText, isUser: true }]);

    // 2. Is it a question? Calculate and answer
    if (result.isQuery) {
      let responseText = "I couldn't quite understand that query.";
      const now = new Date();
      
      if (result.queryType === 'balance') {
        responseText = `Your current total balance is ${formatCurrency(balance, settings.currency)}.`;
      } 
      else if (result.queryType === 'spend_total' || result.queryType === 'spend_category') {
        // Filter by time
        let relevantTx = transactions.filter(t => t.type === 'expense');
        
        if (result.timePeriod === 'today') {
           const todayStr = formatDateForInput(now);
           relevantTx = relevantTx.filter(t => t.date === todayStr);
        } else if (result.timePeriod === 'week') {
           const start = getStartOfWeek(now);
           relevantTx = relevantTx.filter(t => parseLocalDate(t.date) >= start);
        } else if (result.timePeriod === 'month') {
           relevantTx = relevantTx.filter(t => {
             const d = parseLocalDate(t.date);
             return d.getMonth() === now.getMonth() && d.getFullYear() === now.getFullYear();
           });
        } else if (result.timePeriod === 'year') {
           relevantTx = relevantTx.filter(t => parseLocalDate(t.date).getFullYear() === now.getFullYear());
        }

        if (result.queryType === 'spend_category' && result.queryTarget) {
           relevantTx = relevantTx.filter(t => t.categoryId === result.queryTarget);
           const catName = categories.find(c => c.id === result.queryTarget)?.name || 'that category';
           const sum = relevantTx.reduce((acc, t) => acc + t.amount, 0);
           const timeLabel = result.timePeriod === 'all' ? 'in total' : `this ${result.timePeriod}`;
           responseText = `You spent ${formatCurrency(sum, settings.currency)} on ${catName} ${timeLabel}.`;
        } else {
           const sum = relevantTx.reduce((acc, t) => acc + t.amount, 0);
           const timeLabel = result.timePeriod === 'all' ? 'in total' : `this ${result.timePeriod}`;
           responseText = `You spent a total of ${formatCurrency(sum, settings.currency)} ${timeLabel}.`;
        }
      } 
      else if (result.queryType === 'budget_status') {
         // Simple check: are we overall under budget for the month?
         // Could be enhanced to check specific category if a target is provided.
         const monthExp = transactions
           .filter(t => t.type === 'expense' && parseLocalDate(t.date).getMonth() === now.getMonth())
           .reduce((acc, t) => acc + t.amount, 0);
         const totalBudget = categories.reduce((sum, c) => sum + (c.budget || 0), 0);
         
         if (totalBudget === 0) {
           responseText = "You haven't set up any budgets yet.";
         } else {
           const remaining = totalBudget - monthExp;
           if (remaining < 0) {
              responseText = `You are over your total budget by ${formatCurrency(Math.abs(remaining), settings.currency)} this month.`;
           } else {
              responseText = `You have ${formatCurrency(remaining, settings.currency)} left to spend this month. You're on track!`;
           }
         }
      }

      // Add bot response
      setTimeout(() => {
         setSmartMessages(prev => [...prev, { text: responseText, isUser: false }]);
      }, 500); // slight delay for feel

    } else {
      // 3. It's a dictation to add a transaction
      setSmartData(result);
      setQuickAddType(result.type);
      setTimeout(() => {
        setSmartMessages(prev => [...prev, { text: `Alright! Opening the editor to log ${result.type === 'income' ? 'income' : 'an expense'} of ${formatCurrency(result.amount, settings.currency)}...`, isUser: false }]);
      }, 300);
      setTimeout(() => {
        setShowAddModal(true);
        // Optionally auto-close smart modal? 
        // setShowSmartInput(false);
      }, 1000);
    }
  };

  const handleExportPDF = async () => {
    setIsLoading(true);
    try {
      // Need to filter data here or use pre-filtered?
      // App.tsx uses filteredReportData in render. We should access it or re-filter.
      // But filteredReportData is block-scoped in render. 
      // We can re-calculate or move logic. 
      // For simplicity, let's just use 'transactions' and let the service filter, OR assume the service takes all and filters.
      // Actually ReportService takes "transactions" and calculates. But if we want to export the *current view*, we should pass the same filter logic.
      // Re-implementing filter logic briefly here:
      const tExports = transactions.filter(t => {
        const tDate = parseLocalDate(t.date);
        if (reportPeriod === 'year') return tDate.getFullYear() === viewDate.getFullYear();
        if (reportPeriod === 'month') return tDate.getFullYear() === viewDate.getFullYear() && tDate.getMonth() === viewDate.getMonth();
        const start = getStartOfWeek(viewDate);
        const end = getEndOfWeek(viewDate);
        start.setHours(0, 0, 0, 0); end.setHours(23, 59, 59, 999);
        return tDate.getTime() >= start.getTime() && tDate.getTime() <= end.getTime();
      });

      await generatePDFReport(tExports, categories, viewDate, reportPeriod, settings.currency);
    } catch (e) {
      Alert.alert("Error", "Failed to generate PDF");
    } finally {
      setIsLoading(false);
    }
  };

  return (
    <GestureHandlerRootView style={{ flex: 1 }}>
      <SafeAreaView style={[styles.container, dynamicStyles.container]}>
        {/* Global In-App Toast (Premium design) */}
        {widgetAddFeedback && (() => {
          const isWarning = widgetAddFeedback.includes('⚠️');
          const cleanMessage = widgetAddFeedback.replace('⚠️', '').trim();
          const IconComponent = isWarning ? AlertTriangle : CheckCircle2;
          
          // Premium Colors
          const successColors = ['#00B894', '#009432']; // Emerald to Forest
          const warningColors = ['#FF7675', '#D63031']; // Soft Red to Dark Red
          const accentColor = isWarning ? warningColors[0] : successColors[0];
          
          return (
            <View style={[styles.toast, { 
              backgroundColor: theme === 'dark' ? 'rgba(30,30,30,0.85)' : 'rgba(255,255,255,0.9)',
              borderColor: accentColor + '40',
            }]}>
              <View style={{ 
                width: 36, 
                height: 36, 
                borderRadius: 18, 
                backgroundColor: accentColor + '20', 
                alignItems: 'center', 
                justifyContent: 'center',
                borderWidth: 1,
                borderColor: accentColor + '30'
              }}>
                <IconComponent size={20} color={accentColor} />
              </View>
              <View style={{ flex: 1, marginLeft: 12 }}>
                <Text style={{ 
                  color: theme === 'dark' ? '#FFFFFF' : '#1C1C1E', 
                  fontWeight: '700', 
                  fontSize: 14,
                  letterSpacing: -0.2
                }}>
                  {cleanMessage}
                </Text>
              </View>
            </View>
          );
        })()}

        <StatusBar barStyle={theme === 'dark' ? "light-content" : "dark-content"} backgroundColor={colors.background} />

        {/* BODY */}
        <View style={styles.content}>
          {activeTab === 'records' && (
            <TransactionList
              groupedTransactions={groupedTransactions}
              categories={categories}
              onView={(t) => setViewingTransaction(t)}
              onEdit={(t) => {
                setViewingTransaction(null);
                setEditingTransactionId(t.id);
                setShowAddModal(true);
              }}
              onDelete={deleteTransaction}
              searchQuery={searchQuery}
              selectedSpecificDate={selectedDate}
              listHeader={
                <View>
                  <HomeHeader
                    settings={settings}
                    notifications={notifications}
                    balance={balance}
                    totalIncome={totalIncome}
                    totalExpense={totalExpense}
                    isCalendarOpen={isCalendarOpen}
                    setIsCalendarOpen={setIsCalendarOpen}
                    setShowNotifications={setShowNotifications}
                    calendarViewDate={calendarViewDate}
                    setCalendarViewDate={setCalendarViewDate}
                    transactions={transactions}
                    selectedDate={selectedDate}
                    setSelectedDate={setSelectedDate}
                    handleDayClick={handleDayClick}
                    onQuickAdd={handleQuickAdd}
                    onOpenSplitBill={() => setShowSplitModal(true)}
                    onOpenSmartInput={() => setShowSmartInput(true)}
                    categories={categories}
                    debts={debts}
                    homeFilterDate={homeFilterDate}
                    setHomeFilterDate={setHomeFilterDate}
                    historyFilter={historyFilter}
                    setHistoryFilter={setHistoryFilter}
                  />
                  <View style={{ paddingHorizontal: 16 }}>
                    {settings.enableWallets && (
                      <WalletsList
                        wallets={computedWallets}
                        settings={settings}
                        onAdd={() => { setEditingWallet(null); setShowWalletsModal(true); }}
                        onEdit={(w) => { setEditingWallet(w); setShowWalletsModal(true); }}
                      />
                    )}
                  </View>
                  {settings.showSearchBar && (
                    <View style={{ paddingHorizontal: 16, marginBottom: 8 }}>
                      <SearchBar value={searchQuery} onChange={setSearchQuery} />
                    </View>
                  )}
                </View>
              }
              wallets={computedWallets}
            />
          )}

          {activeTab === 'charts' && (
            <View style={{ flex: 1 }}>
              <ReportHeader
                reportType={reportType}
                setReportType={setReportType}
                reportPeriod={reportPeriod}
                setReportPeriod={setReportPeriod}
                viewDate={viewDate}
                setViewDate={setViewDate}
                detailedTimeline={false}
                onExport={handleExportPDF}
              />
              <ScrollView showsVerticalScrollIndicator={false} contentContainerStyle={{ paddingBottom: 100 }}>
                <View style={{ paddingHorizontal: 16 }}>
                  <HealthScoreWidget
                    transactions={baseTransactions}
                    categories={categories}
                    debts={debts}
                    balance={balance}
                  />
                </View>
                <ReportCharts
                  reportType={reportType}
                  categories={categories}
                  filteredData={filteredReportData}
                  allTransactions={transactions}
                  reportPeriod={reportPeriod}
                  viewDate={viewDate}
                  currency={settings.currency}
                />
              </ScrollView>
            </View>
          )}

          {activeTab === 'assets' && (
            <AssetsList
              assets={assets}
              settings={settings}
              onAdd={() => {
                setEditingAsset(null);
                setShowAssetModal(true);
              }}
              onEdit={(asset) => {
                setEditingAsset(asset);
                setShowAssetModal(true);
              }}
              onDelete={handleDeleteAsset}
              onToggleInclude={(val) => setSettings({ ...settings, enableAssetBalance: val })}
            />
          )}

          {activeTab === 'me' && (
            <ScrollView style={styles.meContainer} contentContainerStyle={{ paddingBottom: 100 }}>
              <View style={styles.profileHeader}>
                <View style={[styles.avatar, { backgroundColor: colors.primary }]}>
                  <User size={32} color={theme === 'dark' ? '#121212' : '#ffffff'} />
                </View>
                <Text style={[styles.profileName, dynamicStyles.text]}>My Finance</Text>
              </View>

              {/* Savings Goals Section */}
              <View style={styles.section}>
                <View style={styles.sectionHeader}>
                  <Text style={[styles.sectionTitle, dynamicStyles.text]}>Savings Goals</Text>
                  <TouchableOpacity onPress={() => setShowGoalModal(true)}>
                    <Plus size={20} color={colors.primary} />
                  </TouchableOpacity>
                </View>
                {goals.length === 0 ? (
                  <Text style={[styles.emptyText, dynamicStyles.textSec]}>No goals set yet.</Text>
                ) : (
                  goals.map(g => {
                    const progress = Math.min(100, (g.currentAmount / g.targetAmount) * 100);
                    const isExceeded = g.targetDate ? parseLocalDate(g.targetDate) < new Date() && g.currentAmount < g.targetAmount : false;
                    return (
                    <TouchableOpacity
                      onPress={() => setSelectedGoal(g)}
                      onLongPress={() => deleteGoal(g.id)}
                      key={g.id}
                      style={[styles.goalCard, dynamicStyles.card]}
                    >
                      <View style={[styles.iconBox, { backgroundColor: g.color }]}>
                        <Target size={18} color="white" />
                      </View>
                      <View style={{ flex: 1 }}>
                        <View style={{ flexDirection: 'row', justifyContent: 'space-between', marginBottom: 4 }}>
                          <Text style={[styles.cardTitle, dynamicStyles.text]}>{g.name}</Text>
                          <Text style={[styles.cardAmount, dynamicStyles.text]}>
                            {formatCurrency(g.currentAmount, settings.currency)} / {formatCurrency(g.targetAmount, settings.currency)}
                          </Text>
                        </View>
                        {g.targetDate ? (
                          <Text style={{ fontSize: 11, color: isExceeded ? colors.danger : colors.textSecondary, marginBottom: 4 }}>
                            {isExceeded ? '⚠️ Date exceeded' : `📅 ${g.targetDate}`}
                          </Text>
                        ) : null}
                        <View style={[styles.progressBarBg, { backgroundColor: colors.border, marginTop: 2 }]}>
                          <View style={[styles.progressBarFill, { width: `${progress}%`, backgroundColor: g.color }]} />
                        </View>
                      </View>
                    </TouchableOpacity>
                    );
                  })
                )}
              </View>

              {/* Subscriptions Button */}
              <View style={styles.section}>
                <TouchableOpacity onPress={() => setShowSubModal(true)} style={[{ flexDirection: 'row', alignItems: 'center', padding: 16, borderRadius: 16, justifyContent: 'space-between' }, dynamicStyles.card]}>
                  <View style={{ flexDirection: 'row', alignItems: 'center', gap: 12 }}>
                    <View style={{ width: 40, height: 40, borderRadius: 12, backgroundColor: theme === 'dark' ? '#333' : '#f0f0f0', alignItems: 'center', justifyContent: 'center' }}>
                      <Calendar size={20} color={colors.primary} />
                    </View>
                    <View>
                      <Text style={[{ fontWeight: 'bold', fontSize: 16 }, dynamicStyles.text]}>Subscriptions</Text>
                      <Text style={[{ fontSize: 12 }, dynamicStyles.textSec]}>Manage recurring expenses</Text>
                    </View>
                  </View>
                  <ChevronRight size={20} color={colors.textSecondary} />
                </TouchableOpacity>
              </View>

              {/* Financial Health Score */}
              <View style={styles.section}>
                <View style={styles.sectionHeader}>
                  <Text style={[styles.sectionTitle, dynamicStyles.text]}>Financial Health Score</Text>
                </View>
                <HealthScoreWidget transactions={transactions} categories={categories} debts={debts} balance={balance} />
              </View>

              {/* Debts Section */}
              <View style={styles.section}>
                <View style={styles.sectionHeader}>
                  <Text style={[styles.sectionTitle, dynamicStyles.text]}>Debts</Text>
                  <TouchableOpacity onPress={() => setShowDebtModal(true)}>
                    <Plus size={20} color={colors.primary} />
                  </TouchableOpacity>
                </View>
                {debts.length === 0 ? (
                  <Text style={[styles.emptyText, dynamicStyles.textSec]}>No debt records.</Text>
                ) : (
                  debts.map(d => {
                    const isOwesMe = d.type === 'owes_me';
                    const paid = d.paidAmount || 0;
                    const progress = Math.min(100, (paid / d.amount) * 100);

                    return (
                      <TouchableOpacity
                        key={d.id}
                        style={[styles.debtCard, dynamicStyles.card]}
                        onPress={() => setSelectedDebt(d)}
                        onLongPress={() => deleteDebt(d.id)}
                      >
                        <View style={[styles.iconBox, { backgroundColor: isOwesMe ? '#10b981' : '#ef4444' }]}>
                          <CreditCard size={18} color="white" />
                        </View>
                        <View style={{ flex: 1 }}>
                          <View style={{ flexDirection: 'row', justifyContent: 'space-between' }}>
                            <Text style={[styles.cardTitle, dynamicStyles.text]}>{d.person}</Text>
                            <Text style={[styles.cardAmount, { color: isOwesMe ? '#10b981' : '#ef4444' }]}>
                              {formatCurrency(d.amount, settings.currency)}
                            </Text>
                          </View>
                          <Text style={[styles.subText, dynamicStyles.textSec]}>{isOwesMe ? 'Owes you' : 'You owe'} {d.dueDate ? `• Due ${d.dueDate}` : ''}</Text>

                          {/* Progress Bar for Debt */}
                          <View style={[styles.progressBarBg, { backgroundColor: colors.border }]}>
                            <View style={[styles.progressBarFill, { width: `${progress}%`, backgroundColor: isOwesMe ? '#10b981' : '#ef4444' }]} />
                          </View>
                          <Text style={{ fontSize: 10, color: colors.textSecondary, marginTop: 4, textAlign: 'right' }}>
                            {paid > 0 ? `${formatCurrency(paid, settings.currency)} paid` : 'No payment yet'}
                          </Text>
                        </View>
                      </TouchableOpacity>
                    );
                  })
                )}
              </View>

              {/* Management Links */}
              <View style={styles.menuGroup}>
                <TouchableOpacity style={styles.menuItem} onPress={() => setShowBudgetModal(true)}>
                  <View style={styles.menuLeft}>
                    <Banknote size={20} color={colors.textSecondary} />
                    <Text style={[styles.menuText, dynamicStyles.text]}>Monthly Budgets</Text>
                  </View>
                  <ChevronRight size={16} color={colors.text} />
                </TouchableOpacity>
                <TouchableOpacity style={styles.menuItem} onPress={() => setShowSettingsModal(true)}>
                  <View style={styles.menuLeft}>
                    <Settings size={20} color={colors.textSecondary} />
                    <Text style={[styles.menuText, dynamicStyles.text]}>Currency & Settings</Text>
                  </View>
                  <ChevronRight size={16} color={colors.text} />
                </TouchableOpacity>
              </View>
            </ScrollView>
          )}
        </View>

        {/* FAB (Only on Records tab) */}
        {
          activeTab === 'records' && (
            <TouchableOpacity
              style={[styles.fab, { backgroundColor: colors.primary, shadowColor: colors.primary }]}
              onPress={() => handleQuickAdd('expense')}
              activeOpacity={0.8}
            >
              <Plus size={32} color={theme === 'dark' ? 'black' : 'white'} />
            </TouchableOpacity>
          )
        }

        {/* NAVBAR */}
        <View style={[styles.navbar, dynamicStyles.navbar]}>
          <TouchableOpacity onPress={() => setActiveTab('records')} style={styles.navItem}>
            <LayoutGrid size={24} color={activeTab === 'records' ? dynamicStyles.activeTab : dynamicStyles.inactiveTab} />
            <Text style={[styles.navText, { color: activeTab === 'records' ? dynamicStyles.activeTab : dynamicStyles.inactiveTab }]}>Home</Text>
          </TouchableOpacity>
          <TouchableOpacity onPress={() => setActiveTab('charts')} style={styles.navItem}>
            <PieChart size={24} color={activeTab === 'charts' ? dynamicStyles.activeTab : dynamicStyles.inactiveTab} />
            <Text style={[styles.navText, { color: activeTab === 'charts' ? dynamicStyles.activeTab : dynamicStyles.inactiveTab }]}>Report</Text>
          </TouchableOpacity>
          <TouchableOpacity onPress={() => setActiveTab('assets')} style={styles.navItem}>
            <Coins size={24} color={activeTab === 'assets' ? dynamicStyles.activeTab : dynamicStyles.inactiveTab} />
            <Text style={[styles.navText, { color: activeTab === 'assets' ? dynamicStyles.activeTab : dynamicStyles.inactiveTab }]}>Assets</Text>
          </TouchableOpacity>
          <TouchableOpacity onPress={() => setActiveTab('me')} style={styles.navItem}>
            <User size={24} color={activeTab === 'me' ? dynamicStyles.activeTab : dynamicStyles.inactiveTab} />
            <Text style={[styles.navText, { color: activeTab === 'me' ? dynamicStyles.activeTab : dynamicStyles.inactiveTab }]}>Me</Text>
          </TouchableOpacity>
        </View>

        {/* MODALS */}
        <AddTransactionModal
          isOpen={showAddModal}
          onClose={() => { setShowAddModal(false); setSmartData(null); setEditingRecurringProfile(null); }}
          onSave={saveTransaction}
          categories={categories}
          initialData={
            editingTransactionId
              ? transactions.find(t => t.id === editingTransactionId)
              : smartData
                ? { id: 'new', amount: smartData!.amount, type: smartData!.type, categoryId: smartData!.categoryId, note: smartData!.note, date: formatDateForInput(new Date()) } as Transaction
                : null
          }
          initialRecurringProfile={editingRecurringProfile}
          defaultType={quickAddType}
          settings={settings}
          wallets={wallets}
          onAddCategory={() => { }}
          isCreatingCategory={false}
          setIsCreatingCategory={() => { }}
          newCategoryName=""
          setNewCategoryName={() => { }}
          onOpenSettings={() => {
            setShowAddModal(false);
            // slight delay so the AddTransaction modal closes cleanly before mounting Category modal
            setTimeout(() => setShowCategorySettingsModal(true), 50);
          }}
          transactions={transactions}
        />
        <BudgetModal
          isOpen={showBudgetModal}
          onClose={() => setShowBudgetModal(false)}
          categories={categories}
          onBulkUpdateBudgets={handleBulkUpdateBudgets}
          currencySymbol={settings.currency === 'USD' ? '$' : '€'}
        />
        <GoalModal
          isOpen={showGoalModal}
          onClose={() => setShowGoalModal(false)}
          onSave={addGoal}
          currencySymbol={settings.currency === 'USD' ? '$' : '€'}
        />
        <OnboardingGuide
          isVisible={showOnboarding}
          onFinish={() => {
            setShowOnboarding(false);
            setSettings(prev => ({ ...prev, hasSeenOnboarding: true }));
          }}
          onSkip={() => {
            setShowOnboarding(false);
            setSettings(prev => ({ ...prev, hasSeenOnboarding: true }));
          }}
        />
        <AddSavingsModal
          isOpen={!!selectedGoal}
          onClose={() => setSelectedGoal(null)}
          goal={selectedGoal}
          onSave={updateGoalAmount}
          currencySymbol={settings.currency === 'USD' ? '$' : '€'}
        />
        <DebtModal
          isOpen={showDebtModal}
          onClose={() => setShowDebtModal(false)}
          onSave={addDebt}
          currencySymbol={settings.currency === 'USD' ? '$' : '€'}
        />
        <PayDebtModal
          isOpen={!!selectedDebt}
          onClose={() => setSelectedDebt(null)}
          debt={selectedDebt}
          onSave={repayDebt}
          onDelete={deleteDebt}
          onForceComplete={forceCompleteDebt}
          onEdit={editDebt}
          currencySymbol={settings.currency === 'USD' ? '$' : '€'}
        />

        <SplitBillModal
          isOpen={showSplitModal}
          onClose={() => setShowSplitModal(false)}
          currency={settings.currency}
          onSaveShare={handleSaveSplitShare}
        />

        {showSubModal && (
          <SubscriptionModal
            isOpen={showSubModal}
            onClose={() => setShowSubModal(false)}
            profiles={recurringProfiles}
            categories={categories}
            currency={settings.currency}
            onDelete={deleteRecurringProfile}
            onAdd={(type) => {
              setShowSubModal(false);
              setQuickAddType(type);
              setDefaultRecurring(true);
              setEditingTransactionId(null);
              setEditingRecurringProfile(null);
              setShowAddModal(true);
            }}
            onEdit={(profile) => {
              setShowSubModal(false);
              setEditingRecurringProfile(profile);
              setEditingTransactionId(null);
              setQuickAddType(profile.type);
              setShowAddModal(true);
            }}
          />
        )}

        <SmartInputModal
          isOpen={showSmartInput}
          onClose={() => setShowSmartInput(false)}
          onProcess={handleSmartProcess}
          messages={smartMessages}
        />

        <SettingsModal
          isOpen={showSettingsModal}
          onClose={() => setShowSettingsModal(false)}
          categories={categories}
          settings={settings}
          onUpdateSettings={setSettings}
          onClearData={resetData}
          onSendShortcut={handleSendShortcut}
          onSendPreset={handleSendPreset}
          onExportCSV={() => exportToCSV(transactions, categories, wallets)}
          onExportPDF={() => {
            const now = new Date();
            generatePDFReport(transactions, categories, now, 'month', settings.currency);
          }}
          onOpenHelp={() => {
            setShowSettingsModal(false);
            // Small delay before opening next modal for smooth transition
            setTimeout(() => setShowHelpModal(true), 50);
          }}
        />

        <HelpModal
          isOpen={showHelpModal}
          onClose={() => setShowHelpModal(false)}
          onOpenTutorial={() => setShowOnboarding(true)}
        />

        <AssetModal
          isOpen={showAssetModal}
          onClose={() => setShowAssetModal(false)}
          onSave={handleSaveAsset}
          initialData={editingAsset}
          settings={settings}
        />

        <WalletsModal
          isOpen={showWalletsModal}
          onClose={() => setShowWalletsModal(false)}
          onSave={handleSaveWallet}
          initialData={editingWallet || null}
          settings={settings}
        />

        {/* Notifications Modal (Combined History & Alerts) */}
        <Modal visible={showNotifications} animationType="fade" transparent onRequestClose={() => setShowNotifications(false)}>
          <View style={styles.modalOverlay}>
            <View style={[styles.notificationBox, dynamicStyles.card]}>
              <View style={[styles.notifHeader, { borderBottomColor: colors.border }]}>
                <View>
                  <Text style={[styles.notifTitle, dynamicStyles.text]}>Notifications</Text>
                  {notifications.filter(n => !n.isRead).length > 0 && (
                    <TouchableOpacity onPress={markAllNotificationsAsRead}>
                      <Text style={{ color: colors.primary, fontSize: 12, fontWeight: 'bold', marginTop: 2 }}>Mark all as read</Text>
                    </TouchableOpacity>
                  )}
                </View>
                <TouchableOpacity onPress={() => setShowNotifications(false)}>
                  <Plus size={24} color={colors.text} style={{ transform: [{ rotate: '45deg' }] }} />
                </TouchableOpacity>
              </View>

              {/* Tab Switcher */}
              {(() => {
                const warnings = notifications.filter(n => n.type === 'alert' || n.type === 'debt');
                const general = notifications.filter(n => n.type === 'success');
                return (
                  <>
                    <View style={{ flexDirection: 'row', marginBottom: 16, gap: 8 }}>
                      <TouchableOpacity
                        onPress={() => setNotifTab('warnings')}
                        style={{
                          flex: 1, paddingVertical: 8, borderRadius: 10, alignItems: 'center',
                          backgroundColor: notifTab === 'warnings' ? 'rgba(255,69,58,0.15)' : colors.card,
                          borderWidth: 1, borderColor: notifTab === 'warnings' ? colors.danger : colors.border,
                        }}
                      >
                        <Text style={{ color: notifTab === 'warnings' ? colors.danger : colors.textSecondary, fontWeight: 'bold', fontSize: 12 }}>
                          ⚠️ Warnings{warnings.length > 0 ? ` (${warnings.length})` : ''}
                        </Text>
                      </TouchableOpacity>
                      <TouchableOpacity
                        onPress={() => setNotifTab('general')}
                        style={{
                          flex: 1, paddingVertical: 8, borderRadius: 10, alignItems: 'center',
                          backgroundColor: notifTab === 'general' ? 'rgba(78,205,196,0.15)' : colors.card,
                          borderWidth: 1, borderColor: notifTab === 'general' ? colors.success : colors.border,
                        }}
                      >
                        <Text style={{ color: notifTab === 'general' ? colors.success : colors.textSecondary, fontWeight: 'bold', fontSize: 12 }}>
                          📣 General{general.length > 0 ? ` (${general.length})` : ''}
                        </Text>
                      </TouchableOpacity>
                    </View>

                    <ScrollView>
                      {notifTab === 'warnings' ? (
                        warnings.length > 0 ? (
                          warnings.map(n => (
                            <TouchableOpacity 
                              key={n.id} 
                              onPress={() => markNotificationAsRead(n.id)}
                              style={{
                                backgroundColor: n.type === 'debt' ? 'rgba(255,165,0,0.12)' : 'rgba(255,69,58,0.12)',
                                borderRadius: 14, padding: 14, marginBottom: 8,
                                borderLeftWidth: 3,
                                borderLeftColor: n.type === 'debt' ? '#FFA500' : colors.danger,
                                opacity: n.isRead ? 0.6 : 1
                              }}
                            >
                               <View style={{ flexDirection: 'row', alignItems: 'center', gap: 10 }}>
                                 <View style={[styles.iconBox, {
                                   backgroundColor: n.type === 'debt' ? '#FFA500' : colors.danger,
                                   width: 30, height: 30, borderRadius: 15
                                 }]}>
                                   <AlertTriangle size={14} color="white" />
                                 </View>
                                 <View style={{ flex: 1 }}>
                                   <View style={{ flexDirection: 'row', alignItems: 'center', gap: 6 }}>
                                     {!n.isRead && <View style={{ width: 8, height: 8, borderRadius: 4, backgroundColor: colors.danger }} />}
                                     <Text style={{ color: colors.text, fontWeight: '600', fontSize: 14 }}>{n.title}</Text>
                                   </View>
                                   <Text style={{ color: colors.textSecondary, fontSize: 11, marginTop: 2 }}>
                                     {n.date} {n.amount > 0 ? `• ${formatCurrency(n.amount, settings.currency)}` : ''}
                                   </Text>
                                 </View>
                               </View>
                            </TouchableOpacity>
                          ))
                        ) : (
                          <Text style={{ color: colors.textSecondary, textAlign: 'center', padding: 20 }}>No warnings 🎉</Text>
                        )
                      ) : (
                        general.length > 0 ? (
                          general.map(n => (
                            <TouchableOpacity 
                              key={n.id} 
                              onPress={() => markNotificationAsRead(n.id)}
                              style={[styles.notifItem, { opacity: n.isRead ? 0.6 : 1 }]}
                            >
                               <View style={[styles.iconBox, {
                                 backgroundColor: colors.success,
                                 width: 28, height: 28, borderRadius: 14
                               }]}>
                                 <CheckCircle2 size={14} color="white" />
                               </View>
                               <View style={{ flex: 1 }}>
                                 <View style={{ flexDirection: 'row', alignItems: 'center', gap: 6 }}>
                                   {!n.isRead && <View style={{ width: 8, height: 8, borderRadius: 4, backgroundColor: colors.danger }} />}
                                   <Text style={[styles.notifText, dynamicStyles.text]}>{n.title}</Text>
                                 </View>
                                 <Text style={[styles.notifSub, dynamicStyles.textSec]}>{n.date} {n.amount > 0 ? `• ${formatCurrency(n.amount, settings.currency)}` : ''}</Text>
                               </View>
                            </TouchableOpacity>
                          ))
                        ) : (
                          <Text style={{ color: colors.textSecondary, textAlign: 'center', padding: 20 }}>No activity yet</Text>
                        )
                      )}
                    </ScrollView>

                    {general.length > 0 && notifTab === 'general' && (
                      <TouchableOpacity
                        style={styles.clearNotifBtn}
                        onPress={() => setNotificationLog([])}
                      >
                        <Text style={styles.clearNotifText}>Clear History</Text>
                      </TouchableOpacity>
                    )}
                  </>
                );
              })()}
            </View>
          </View>
        </Modal>

        <DayDetailModal
          visible={showDayDetail}
          onClose={() => setShowDayDetail(false)}
          date={detailDate || new Date()}
          transactions={detailDate ? transactions.filter(t => t.date === formatDateForInput(detailDate)) : []}
          categories={categories}
          onView={(t) => setViewingTransaction(t)}
          onEdit={(t) => {
            setViewingTransaction(null);
            setEditingTransactionId(t.id);
            setShowAddModal(true);
          }}
          onDelete={deleteTransaction}
          currency={settings.currency}
        />

        <TransactionDetailModal
          visible={!!viewingTransaction}
          onClose={() => setViewingTransaction(null)}
          transaction={viewingTransaction}
          category={viewingTransaction ? categories.find(c => c.id === viewingTransaction.categoryId) : undefined}
          onEdit={(t) => {
            setViewingTransaction(null);
            setEditingTransactionId(t.id);
            setShowAddModal(true);
          }}
          onDelete={(id) => {
            setViewingTransaction(null);
            deleteTransaction(id);
          }}
          currency={settings.currency}
        />

        <AddCategoryModal
          visible={showAddCategoryModal}
          onClose={() => {
            setShowAddCategoryModal(false);
            setEditingCategory(null);
            // After editing or saving, user probably wants to return to settings
            setTimeout(() => setShowCategorySettingsModal(true), 50);
          }}
          onSave={handleSaveCategory}
          initialCategory={editingCategory}
        />

        <CategorySettingsModal
          visible={showCategorySettingsModal}
          onClose={() => {
            setShowCategorySettingsModal(false);
          }}
          categories={categories}
          onDeleteCategory={deleteCategory}
          onEditCategory={(cat) => {
            setEditingCategory(cat);
            setShowCategorySettingsModal(false);
            setTimeout(() => setShowAddCategoryModal(true), 50);
          }}
          onReorderCategory={handleReorderCategory}
          onAddPress={() => {
            setShowCategorySettingsModal(false);
            setEditingCategory(null);
            setTimeout(() => setShowAddCategoryModal(true), 50);
          }}
        />
      </SafeAreaView >
    </GestureHandlerRootView>
  );
}

// Export the wrapped app
export default function App() {
  return (
    <SafeAreaProvider>
      <ErrorBoundary>
        <MainApp />
      </ErrorBoundary>
    </SafeAreaProvider>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1 },
  content: { flex: 1 },
  fab: {
    position: 'absolute', bottom: 100, right: 20, width: 56, height: 56, borderRadius: 28,
    alignItems: 'center', justifyContent: 'center',
    shadowOpacity: 0.3, shadowRadius: 10, elevation: 5
  },
  navbar: {
    flexDirection: 'row', justifyContent: 'space-around', paddingVertical: 10, paddingBottom: 16,
    borderTopWidth: 1
  },
  navItem: { alignItems: 'center' },
  navText: { fontSize: 10, marginTop: 4 },
  centerView: { flex: 1, alignItems: 'center', justifyContent: 'center', gap: 16 },

  // Me Tab Styles
  meContainer: { padding: 16 },
  profileHeader: { flexDirection: 'row', alignItems: 'center', marginBottom: 24, gap: 12 },
  avatar: { width: 56, height: 56, borderRadius: 28, alignItems: 'center', justifyContent: 'center' },
  profileName: { fontSize: 22, fontWeight: 'bold' },
  section: { marginBottom: 24 },
  sectionHeader: { flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center', marginBottom: 10 },
  sectionTitle: { fontSize: 16, fontWeight: 'bold' },
  emptyText: { fontStyle: 'italic' },
  goalCard: { padding: 14, borderRadius: 14, flexDirection: 'row', alignItems: 'center', gap: 10, marginBottom: 10 },
  iconBox: { width: 36, height: 36, borderRadius: 18, alignItems: 'center', justifyContent: 'center' },
  cardTitle: { fontWeight: 'bold', fontSize: 14 },
  cardAmount: { fontWeight: 'bold', fontSize: 14 },
  progressBarBg: { height: 4, borderRadius: 2, marginTop: 8, width: '100%' },
  progressBarFill: { height: 4, borderRadius: 2, backgroundColor: '#ffd700' },
  debtCard: { padding: 14, borderRadius: 14, flexDirection: 'row', alignItems: 'center', gap: 10, marginBottom: 10 },
  subText: { fontSize: 12, marginTop: 2, marginBottom: 4 },
  dateText: { fontSize: 10, marginTop: 4 },
  menuGroup: { borderRadius: 16, padding: 8, marginBottom: 24 },
  menuItem: { flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center', padding: 14 },
  menuLeft: { flexDirection: 'row', alignItems: 'center', gap: 10 },
  menuText: { fontSize: 15 },

  // Notification Modal
  modalOverlay: { flex: 1, backgroundColor: 'rgba(0,0,0,0.5)', justifyContent: 'center', padding: 20 },
  notificationBox: { borderRadius: 20, maxHeight: '60%', padding: 20 },
  notifHeader: { flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center', marginBottom: 20 },
  notifTitle: { fontSize: 18, fontWeight: 'bold' },
  notifItem: { flexDirection: 'row', alignItems: 'center', gap: 10, marginBottom: 14, borderBottomWidth: 1, paddingBottom: 14 },
  dot: { width: 8, height: 8, borderRadius: 4 },
  notifText: { fontWeight: '500' },
  notifSub: { fontSize: 12, marginTop: 2 },
  clearNotifBtn: { alignSelf: 'center', padding: 12 },
  clearNotifText: { color: '#ff6b6b', fontWeight: 'bold' },
  toast: {
    position: 'absolute',
    top: Platform.OS === 'ios' ? 60 : 40,
    left: 16,
    right: 16,
    padding: 12,
    borderRadius: 20,
    flexDirection: 'row',
    alignItems: 'center',
    zIndex: 10000,
    elevation: 10,
    shadowColor: '#000',
    shadowOffset: { width: 0, height: 8 },
    shadowOpacity: 0.25,
    shadowRadius: 16,
    borderWidth: 1.5,
    paddingHorizontal: 14,
    paddingVertical: 12,
  }
});
