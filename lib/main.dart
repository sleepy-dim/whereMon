import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import 'modals/add_transaction_modal.dart';
import 'modals/asset_wallet_modals.dart';
import 'modals/budget_modal.dart';
import 'modals/category_modals.dart';
import 'modals/debt_modals.dart';
import 'modals/detail_modals.dart';
import 'modals/goal_modals.dart';
import 'modals/help_onboarding_modals.dart';
import 'modals/notifications_modal.dart';
import 'modals/settings_modal.dart';
import 'modals/smart_input_modal.dart';
import 'modals/split_bill_modal.dart';
import 'modals/subscription_modal.dart';
import 'models/types.dart';
import 'services/firebase_services.dart';
import 'services/notification_service.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';
import 'utils/formatters.dart';
import 'widgets/assets_list.dart';
import 'widgets/health_score_widget.dart';
import 'widgets/home_header.dart';
import 'widgets/report_charts.dart';
import 'widgets/report_header.dart';
import 'widgets/search_bar_widget.dart';
import 'widgets/transaction_list.dart';
import 'widgets/wallets_list.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FirebaseBootstrap.initialize();
  runApp(
    ChangeNotifierProvider(
      create: (_) => AppState(),
      child: const WhereMoneyApp(),
    ),
  );
}

class WhereMoneyApp extends StatelessWidget {
  const WhereMoneyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeMode = context.select<AppState, String>((s) => s.settings.theme);
    final palette = AppPalette.of(themeMode);

    return MaterialApp(
      title: 'Where Money',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(palette),
      home: const MainShell(),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  @override
  void initState() {
    super.initState();
    NotificationService.instance.setActionHandler((actionId, data) {
      if (!mounted) return;
      final state = context.read<AppState>();
      if (state.settings.enablePersistentNotification) {
        Future.delayed(const Duration(milliseconds: 500), () {
          NotificationService.instance.showPersistentNotification();
        });
      }

      switch (actionId) {
        case NotificationActions.home:
          state.setActiveTab(TabView.records);
          break;
        case NotificationActions.addExpense:
          state.setActiveTab(TabView.records);
          _openAddTransaction(defaultType: TransactionType.expense);
          break;
        case NotificationActions.addIncome:
          state.setActiveTab(TabView.records);
          _openAddTransaction(defaultType: TransactionType.income);
          break;
        case NotificationActions.viewReports:
          state.setActiveTab(TabView.charts);
          break;
      }
    });
  }

  void _openAddTransaction({
    Transaction? initialData,
    RecurringProfile? initialRecurring,
    TransactionType defaultType = TransactionType.expense,
    bool defaultRecurring = false,
  }) {
    final state = context.read<AppState>();
    final palette = AppPalette.of(state.settings.theme);

    showAddTransactionModal(
      context: context,
      categories: state.categories,
      wallets: state.wallets,
      settings: state.settings,
      initialData: initialData,
      initialRecurringProfile: initialRecurring,
      defaultType: defaultType,
      defaultRecurring: defaultRecurring,
      onOpenCategorySettings: () => _openCategorySettings(),
      onSave: state.saveTransaction,
      palette: palette,
    );
  }

  void _openCategorySettings() {
    final state = context.read<AppState>();
    final palette = AppPalette.of(state.settings.theme);

    showCategorySettingsModal(
      context: context,
      categories: state.categories,
      onDeleteCategory: state.deleteCategory,
      onEditCategory: (cat) => _openAddCategory(initialCategory: cat),
      onReorderCategory: state.reorderCategory,
      onAddPress: () => _openAddCategory(),
      palette: palette,
    );
  }

  void _openAddCategory({Category? initialCategory}) {
    final state = context.read<AppState>();
    final palette = AppPalette.of(state.settings.theme);

    showAddCategoryModal(
      context: context,
      initialCategory: initialCategory,
      onSave: (cat) {
        state.saveCategory(cat, editingId: initialCategory?.id);
      },
      palette: palette,
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final palette = AppPalette.of(state.settings.theme);

    if (state.isLoading) {
      return Scaffold(
        backgroundColor: palette.background,
        body: Center(child: CircularProgressIndicator(color: palette.primary)),
      );
    }

    if (state.showOnboarding) {
      return OnboardingOverlay(
        onFinish: state.finishOnboarding,
        onSkip: state.finishOnboarding,
        palette: palette,
      );
    }

    return Scaffold(
      backgroundColor: palette.background,
      body: SafeArea(
        child: Stack(
          children: [
            _buildBody(state, palette),
            if (state.toastMessage != null)
              Positioned(
                top: 12,
                left: 16,
                right: 16,
                child: _ToastBanner(
                  message: state.toastMessage!,
                  palette: palette,
                ),
              ),
          ],
        ),
      ),
      floatingActionButton: state.activeTab == TabView.records
          ? FloatingActionButton(
              onPressed: () => _openAddTransaction(),
              backgroundColor: palette.primary,
              foregroundColor: palette.isDark ? Colors.black : Colors.white,
              shape: const CircleBorder(),
              child: const Icon(LucideIcons.plus, size: 30),
            )
          : null,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: palette.card,
          border: Border(top: BorderSide(color: palette.border)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _NavItem(
                  icon: LucideIcons.layoutGrid,
                  label: 'Home',
                  active: state.activeTab == TabView.records,
                  palette: palette,
                  onTap: () => state.setActiveTab(TabView.records),
                ),
                _NavItem(
                  icon: LucideIcons.pieChart,
                  label: 'Report',
                  active: state.activeTab == TabView.charts,
                  palette: palette,
                  onTap: () => state.setActiveTab(TabView.charts),
                ),
                _NavItem(
                  icon: LucideIcons.coins,
                  label: 'Assets',
                  active: state.activeTab == TabView.assets,
                  palette: palette,
                  onTap: () => state.setActiveTab(TabView.assets),
                ),
                _NavItem(
                  icon: LucideIcons.user,
                  label: 'Account',
                  active: state.activeTab == TabView.me,
                  palette: palette,
                  onTap: () => state.setActiveTab(TabView.me),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(AppState state, AppPalette palette) {
    switch (state.activeTab) {
      case TabView.records:
        return TransactionList(
          groupedTransactions: state.groupedTransactions,
          categories: state.categories,
          wallets: state.computedWallets,
          currency: state.settings.currency,
          onView: (t) => showTransactionDetailModal(
            context: context,
            transaction: t,
            category: state.categories
                .where((c) => c.id == t.categoryId)
                .firstOrNull,
            currency: state.settings.currency,
            onEdit: () => _openAddTransaction(initialData: t),
            onDelete: () => state.deleteTransaction(t.id),
            palette: palette,
          ),
          onEdit: (t) => _openAddTransaction(initialData: t),
          onDelete: state.deleteTransaction,
          palette: palette,
          listHeader: Column(
            children: [
              HomeHeader(
                settings: state.settings,
                notifications: state.notificationLog,
                balance: state.balance,
                totalIncome: state.totalIncome,
                totalExpense: state.totalExpense,
                isCalendarOpen: state.isCalendarOpen,
                onToggleCalendar: state.toggleCalendar,
                onOpenNotifications: () =>
                    showNotificationsModal(context: context, palette: palette),
                calendarViewDate: state.calendarViewDate,
                onCalendarMonthChange: state.setCalendarViewDate,
                transactions: state.transactions,
                selectedDate: state.selectedDate,
                onSelectDate: state.setSelectedDate,
                onDayClick: (date) {
                  final dateStr = formatDateForInput(date);
                  showDayDetailModal(
                    context: context,
                    date: date,
                    transactions: state.transactions
                        .where((t) => t.date == dateStr)
                        .toList(),
                    categories: state.categories,
                    wallets: state.computedWallets,
                    currency: state.settings.currency,
                    onView: (t) => showTransactionDetailModal(
                      context: context,
                      transaction: t,
                      category: state.categories
                          .where((c) => c.id == t.categoryId)
                          .firstOrNull,
                      currency: state.settings.currency,
                      onEdit: () => _openAddTransaction(initialData: t),
                      onDelete: () => state.deleteTransaction(t.id),
                      palette: palette,
                    ),
                    onEdit: (t) => _openAddTransaction(initialData: t),
                    onDelete: state.deleteTransaction,
                    palette: palette,
                  );
                },
                onOpenSplitBill: () => showSplitBillModal(
                  context: context,
                  currency: state.settings.currency,
                  onSaveShare: state.saveSplitShare,
                  palette: palette,
                ),
                onOpenSmartInput: () => showSmartInputModal(
                  context: context,
                  onParsedTransaction: (parsed) => _openAddTransaction(
                    initialData: Transaction(
                      id: 'new',
                      amount: parsed.amount,
                      type: parsed.type,
                      categoryId: parsed.categoryId,
                      date: formatDateForInput(DateTime.now()),
                      note: parsed.note,
                    ),
                    defaultType: parsed.type,
                  ),
                  palette: palette,
                ),
                homeFilterDate: state.homeFilterDate,
                onHomeFilterDateChange: state.setHomeFilterDate,
                historyFilter: state.historyFilter,
                onHistoryFilterChange: state.setHistoryFilter,
                palette: palette,
              ),
              if (state.settings.enableWallets)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: WalletsList(
                    wallets: state.computedWallets,
                    settings: state.settings,
                    onAdd: () => showWalletsModal(
                      context: context,
                      onSave: (name, icon, color, exclude) => state.saveWallet(
                        name: name,
                        icon: icon,
                        color: color,
                        excludeFromTotal: exclude,
                      ),
                      palette: palette,
                    ),
                    onEdit: (w) => showWalletsModal(
                      context: context,
                      initialData: w,
                      onSave: (name, icon, color, exclude) => state.saveWallet(
                        editingId: w.id,
                        name: name,
                        icon: icon,
                        color: color,
                        excludeFromTotal: exclude,
                      ),
                      palette: palette,
                    ),
                    palette: palette,
                  ),
                ),
              if (state.settings.showSearchBar)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: SearchBarWidget(
                    value: state.searchQuery,
                    onChanged: state.setSearchQuery,
                    palette: palette,
                  ),
                ),
            ],
          ),
        );

      case TabView.charts:
        return Column(
          children: [
            ReportHeader(
              reportPeriod: state.reportPeriod,
              onPeriodChange: state.setReportPeriod,
              viewDate: state.viewDate,
              onDateChange: state.setViewDate,
              onExport: state.exportReportPdf,
              reportType: state.reportType,
              onTypeChange: state.setReportType,
              palette: palette,
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(bottom: 100),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    child: HealthScoreWidget(
                      transactions: state.baseTransactions,
                      categories: state.categories,
                      debts: state.debts,
                      balance: state.balance,
                      palette: palette,
                    ),
                  ),
                  ReportCharts(
                    categories: state.categories,
                    filteredData: state.filteredReportData,
                    allTransactions: state.transactions,
                    reportPeriod: state.reportPeriod,
                    viewDate: state.viewDate,
                    currency: state.settings.currency,
                    reportType: state.reportType,
                    palette: palette,
                  ),
                ],
              ),
            ),
          ],
        );

      case TabView.assets:
        return AssetsList(
          assets: state.assets,
          settings: state.settings,
          onAdd: () => showAssetModal(
            context: context,
            onSave: (name, amount, type, note) => state.saveAsset(
              name: name,
              amount: amount,
              type: type,
              note: note,
            ),
            palette: palette,
          ),
          onEdit: (asset) => showAssetModal(
            context: context,
            initialData: asset,
            onSave: (name, amount, type, note) => state.saveAsset(
              editingId: asset.id,
              name: name,
              amount: amount,
              type: type,
              note: note,
            ),
            palette: palette,
          ),
          onDelete: state.deleteAsset,
          palette: palette,
        );

      case TabView.me:
        return _buildMeTab(state, palette);
    }
  }

  Widget _buildMeTab(AppState state, AppPalette palette) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      children: [
        Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: palette.primary,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Icon(
                LucideIcons.user,
                size: 30,
                color: palette.isDark ? const Color(0xFF121212) : Colors.white,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'Account',
              style: TextStyle(
                color: palette.text,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: palette.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: palette.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Cloud backup',
                style: TextStyle(
                  color: palette.text,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                state.signedInEmail ??
                    (FirebaseBootstrap.isConfigured
                        ? 'Sign in with Google to sync your finance data.'
                        : 'Firebase is not configured. See the Firebase setup in README.'),
                style: TextStyle(color: palette.textSecondary, fontSize: 13),
              ),
              if (state.cloudSyncError != null) ...[
                const SizedBox(height: 6),
                Text(
                  state.cloudSyncError!,
                  style: TextStyle(color: palette.danger, fontSize: 12),
                ),
              ],
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed:
                      !FirebaseBootstrap.isConfigured || state.isCloudSyncing
                      ? null
                      : () async {
                          try {
                            if (state.signedInEmail == null) {
                              await state.connectGoogleAccount();
                            } else {
                              await state.disconnectGoogleAccount();
                            }
                          } catch (error) {
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Cloud account action failed: $error',
                                ),
                              ),
                            );
                          }
                        },
                  icon: state.isCloudSyncing
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: palette.primary,
                          ),
                        )
                      : Icon(
                          state.signedInEmail == null
                              ? LucideIcons.cloud
                              : LucideIcons.logOut,
                          size: 18,
                        ),
                  label: Text(
                    state.isCloudSyncing
                        ? 'Syncing...'
                        : state.signedInEmail == null
                        ? 'Connect Google account'
                        : 'Sign out and stop syncing',
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // Savings Goals
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Savings Goals',
              style: TextStyle(
                color: palette.text,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            IconButton(
              onPressed: () => showGoalModal(
                context: context,
                onSave: (name, target, targetDate) =>
                    state.addGoal(name, target, targetDate: targetDate),
                currency: state.settings.currency,
                palette: palette,
              ),
              icon: Icon(LucideIcons.plus, size: 20, color: palette.primary),
            ),
          ],
        ),
        if (state.goals.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: Text(
              'No goals set yet.',
              style: TextStyle(
                color: palette.textSecondary,
                fontStyle: FontStyle.italic,
              ),
            ),
          )
        else
          for (final g in state.goals)
            GestureDetector(
              onTap: () => showAddSavingsModal(
                context: context,
                goal: g,
                onSave: (id, amt, syncWallet) {
                  final reached = state.updateGoalAmount(id, amt, syncWallet);
                  if (reached) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Congratulations! You reached your goal: ${g.name}.',
                        ),
                      ),
                    );
                  }
                },
                currency: state.settings.currency,
                palette: palette,
              ),
              onLongPress: () => state.deleteGoal(g.id),
              child: Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: palette.card,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: palette.border),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: hexToColor(g.color),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        LucideIcons.target,
                        size: 18,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                g.name,
                                style: TextStyle(
                                  color: palette.text,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                              Text(
                                '${formatCurrency(g.currentAmount, state.settings.currency)} / ${formatCurrency(g.targetAmount, state.settings.currency)}',
                                style: TextStyle(
                                  color: palette.text,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(3),
                            child: LinearProgressIndicator(
                              value: g.targetAmount > 0
                                  ? (g.currentAmount / g.targetAmount).clamp(
                                      0.0,
                                      1.0,
                                    )
                                  : 0.0,
                              minHeight: 5,
                              backgroundColor: palette.border,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                hexToColor(g.color),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

        const SizedBox(height: 16),
        // Subscriptions Card
        GestureDetector(
          onTap: () => showSubscriptionModal(
            context: context,
            profiles: state.recurringProfiles,
            categories: state.categories,
            currency: state.settings.currency,
            onDelete: state.deleteRecurringProfile,
            onEdit: (profile) => _openAddTransaction(
              initialRecurring: profile,
              defaultType: profile.type,
              defaultRecurring: true,
            ),
            onAdd: (type) =>
                _openAddTransaction(defaultType: type, defaultRecurring: true),
            palette: palette,
          ),
          child: Container(
            padding: const EdgeInsets.all(16),
            margin: const EdgeInsets.only(bottom: 24),
            decoration: BoxDecoration(
              color: palette.card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: palette.border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: palette.isDark
                            ? const Color(0xFF333333)
                            : const Color(0xFFF0F0F0),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        LucideIcons.calendar,
                        size: 20,
                        color: palette.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Subscriptions',
                          style: TextStyle(
                            color: palette.text,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          'Manage recurring expenses',
                          style: TextStyle(
                            color: palette.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                Icon(
                  LucideIcons.chevronRight,
                  size: 20,
                  color: palette.textSecondary,
                ),
              ],
            ),
          ),
        ),

        // Financial Health Score
        Text(
          'Financial Health Score',
          style: TextStyle(
            color: palette.text,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 10),
        HealthScoreWidget(
          transactions: state.transactions,
          categories: state.categories,
          debts: state.debts,
          balance: state.balance,
          palette: palette,
        ),

        // Debts
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Debts',
              style: TextStyle(
                color: palette.text,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            IconButton(
              onPressed: () => showDebtModal(
                context: context,
                onSave: (person, amount, type, dueDate) =>
                    state.addDebt(person, amount, type, dueDate: dueDate),
                currency: state.settings.currency,
                palette: palette,
              ),
              icon: Icon(LucideIcons.plus, size: 20, color: palette.primary),
            ),
          ],
        ),
        if (state.debts.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: Text(
              'No debt records.',
              style: TextStyle(
                color: palette.textSecondary,
                fontStyle: FontStyle.italic,
              ),
            ),
          )
        else
          for (final d in state.debts)
            GestureDetector(
              onTap: () => showPayDebtModal(
                context: context,
                debt: d,
                onSave: state.repayDebt,
                onDelete: state.deleteDebt,
                onForceComplete: state.forceCompleteDebt,
                onEdit: state.editDebt,
                currency: state.settings.currency,
                palette: palette,
              ),
              onLongPress: () => state.deleteDebt(d.id),
              child: Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: palette.card,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: palette.border),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: d.type == 'owes_me'
                            ? const Color(0xFF10B981)
                            : const Color(0xFFEF4444),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        LucideIcons.creditCard,
                        size: 18,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                d.person,
                                style: TextStyle(
                                  color: palette.text,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                              Text(
                                formatCurrency(
                                  d.amount,
                                  state.settings.currency,
                                ),
                                style: TextStyle(
                                  color: d.type == 'owes_me'
                                      ? const Color(0xFF10B981)
                                      : const Color(0xFFEF4444),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                          Text(
                            '${d.type == 'owes_me' ? 'Owes you' : 'You owe'}${d.dueDate != null ? ' • Due ${d.dueDate}' : ''}',
                            style: TextStyle(
                              color: palette.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(3),
                            child: LinearProgressIndicator(
                              value: d.amount > 0
                                  ? (d.paidAmount / d.amount).clamp(0.0, 1.0)
                                  : 0.0,
                              minHeight: 4,
                              backgroundColor: palette.border,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                d.type == 'owes_me'
                                    ? const Color(0xFF10B981)
                                    : const Color(0xFFEF4444),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

        const SizedBox(height: 16),
        // Management Menu
        ListTile(
          onTap: () => showBudgetModal(
            context: context,
            categories: state.categories,
            onBulkUpdateBudgets: state.bulkUpdateBudgets,
            currency: state.settings.currency,
            palette: palette,
          ),
          leading: Icon(LucideIcons.banknote, color: palette.textSecondary),
          title: Text('Monthly Budgets', style: TextStyle(color: palette.text)),
          trailing: Icon(
            LucideIcons.chevronRight,
            size: 18,
            color: palette.text,
          ),
        ),
        ListTile(
          onTap: () => showSettingsModal(
            context: context,
            settings: state.settings,
            categories: state.categories,
            onUpdateSettings: state.updateSettings,
            onClearData: state.resetData,
            onExportCsv: () => exportToCsv(
              state.transactions,
              state.categories,
              wallets: state.wallets,
            ),
            onExportPdf: state.exportReportPdf,
            onOpenHelp: () => showHelpModal(
              context: context,
              onOpenTutorial: state.openOnboarding,
              palette: palette,
            ),
            palette: palette,
          ),
          leading: Icon(LucideIcons.settings, color: palette.textSecondary),
          title: Text(
            'Currency & Settings',
            style: TextStyle(color: palette.text),
          ),
          trailing: Icon(
            LucideIcons.chevronRight,
            size: 18,
            color: palette.text,
          ),
        ),
      ],
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final AppPalette palette;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.active,
    required this.palette,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = active ? palette.primary : palette.textSecondary;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 22, color: color),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 10,
                fontWeight: active ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ToastBanner extends StatelessWidget {
  final String message;
  final AppPalette palette;

  const _ToastBanner({required this.message, required this.palette});

  @override
  Widget build(BuildContext context) {
    final isWarning = message.startsWith('[Warning]');
    final clean = message.replaceFirst('[Warning]', '').trim();
    final accent = isWarning
        ? const Color(0xFFFF7675)
        : const Color(0xFF00B894);

    return Material(
      color: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: palette.isDark
              ? const Color(0xE01E1E1E)
              : const Color(0xE8FFFFFF),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: accent.withValues(alpha: 0.35), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.25),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.16),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Icon(
                isWarning
                    ? LucideIcons.alertTriangle
                    : LucideIcons.checkCircle2,
                size: 18,
                color: accent,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                clean,
                style: TextStyle(
                  color: palette.text,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
