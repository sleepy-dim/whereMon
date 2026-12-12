

export type TransactionType = 'expense' | 'income' | 'transfer';

export type RecurrenceFrequency = 'daily' | 'weekly' | 'monthly' | 'yearly';

export interface RecurringProfile {
  id: string;
  frequency: RecurrenceFrequency;
  lastGenerated: string; // ISO Date
  nextDueDate: string; // ISO Date
  amount: number;
  type: TransactionType;
  categoryId: string;
  note: string;
  reminderDays?: number[]; // e.g., [] = none, [1] = 1 day before, [1, 3] = 1 and 3 days before
}

export interface Category {
  id: string;
  name: string;
  icon: string;
  type: TransactionType;
  color: string;
  enabled: boolean;
  budget?: number; // Monthly budget limit
}

export interface Transaction {
  id: string;
  amount: number;
  type: TransactionType;
  categoryId: string; // If transfer, could be 'transfer'
  date: string; // ISO string
  note: string;
  recurringId?: string; // Link to profile if generated
  receiptUri?: string;

  // Wallet & Multi-Currency support
  walletId?: string; // Source wallet
  transferWalletId?: string; // Destination wallet if type === 'transfer'
  originalCurrency?: CurrencyCode; // If logged in a foreign currency
  originalAmount?: number; // The amount in the foreign currency
  exchangeRate?: number; // The rate used to convert to the home currency
}

// Optimized for SectionList: 'data' key is required by React Native
export interface DailyGroup {
  date: string; // ISO date YYYY-MM-DD
  data: Transaction[];
  totalExpense: number;
  totalIncome: number;
}

export interface SavingsGoal {
  id: string;
  name: string;
  targetAmount: number;
  currentAmount: number;
  color: string;
  icon: string;
  targetDate?: string;
}

export interface Debt {
  id: string;
  person: string;
  amount: number;
  paidAmount: number; // Track how much has been paid back
  type: 'owes_me' | 'i_owe';
  dueDate?: string;
  completed: boolean;
  reminderEnabled?: boolean; // Per-debt toggle for reminders (defaults to true)
}

export interface NotificationItem {
  id: string;
  title: string;
  amount: number;
  date: string;
  type: 'debt' | 'alert' | 'success';
  isRead: boolean;
  referenceId?: string; // Links to Debt ID or Goal ID for auto-removal
}

export interface Asset {
  id: string;
  name: string;
  amount: number;
  type: 'crypto' | 'gold' | 'stock' | 'real_estate' | 'cash' | 'other';
  note?: string;
  currency?: string;
  lastUpdated: string;
}

export interface AppSettings {
  currency: CurrencyCode;
  enableQuickAddNotification: boolean;
  enablePersistentNotification: boolean;
  enableDebtReminders: boolean;
  quickAddIncludeIncome: boolean;
  theme: 'dark' | 'light';
  enableAssetBalance: boolean;

  // New features
  enableWallets: boolean;
  enableSystemNotifications: boolean;
  widgetShortcuts: number[];
  budgetAlertThresholds: number[]; // e.g. [50, 75, 90]
  defaultExpenseCategoryId?: string;
  defaultIncomeCategoryId?: string;
  showSearchBar: boolean;
  hasSeenOnboarding: boolean;
}

export interface Wallet {
  id: string;
  name: string;
  icon: string;
  color: string;
  balance: number; // Current calculated balance
  excludeFromTotal: boolean;
}

export type CurrencyCode = 'USD' | 'EUR' | 'GBP' | 'JPY' | 'INR' | 'PKR' | 'SAR' | 'AED' | 'CAD' | 'AUD';

export type TabView = 'records' | 'charts' | 'reports' | 'me' | 'assets';

export type ReportPeriod = 'week' | 'month' | 'year';
