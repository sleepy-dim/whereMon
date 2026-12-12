import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../models/types.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'calendar_view.dart';

class HomeHeader extends StatelessWidget {
  final AppSettings settings;
  final List<NotificationItem> notifications;
  final double balance;
  final double totalIncome;
  final double totalExpense;
  final bool isCalendarOpen;
  final VoidCallback onToggleCalendar;
  final VoidCallback onOpenNotifications;
  final DateTime calendarViewDate;
  final ValueChanged<DateTime> onCalendarMonthChange;
  final List<Transaction> transactions;
  final DateTime? selectedDate;
  final ValueChanged<DateTime?> onSelectDate;
  final ValueChanged<DateTime> onDayClick;
  final VoidCallback onOpenSplitBill;
  final VoidCallback onOpenSmartInput;
  final DateTime homeFilterDate;
  final ValueChanged<DateTime> onHomeFilterDateChange;
  final String historyFilter;
  final ValueChanged<String> onHistoryFilterChange;
  final AppPalette palette;

  const HomeHeader({
    super.key,
    required this.settings,
    required this.notifications,
    required this.balance,
    required this.totalIncome,
    required this.totalExpense,
    required this.isCalendarOpen,
    required this.onToggleCalendar,
    required this.onOpenNotifications,
    required this.calendarViewDate,
    required this.onCalendarMonthChange,
    required this.transactions,
    required this.selectedDate,
    required this.onSelectDate,
    required this.onDayClick,
    required this.onOpenSplitBill,
    required this.onOpenSmartInput,
    required this.homeFilterDate,
    required this.onHomeFilterDateChange,
    required this.historyFilter,
    required this.onHistoryFilterChange,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    final hasUnread = notifications.any((n) => !n.isRead);
    final monthYear = DateFormat.yMMMM().format(homeFilterDate);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Image.asset(
                        'assets/images/logo.png',
                        width: 32,
                        height: 32,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => Icon(
                          LucideIcons.wallet,
                          size: 28,
                          color: palette.primary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'My Wallet',
                        style: TextStyle(
                          color: palette.text,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      _HeaderIconButton(
                        icon: LucideIcons.mic,
                        color: palette.text,
                        palette: palette,
                        onTap: onOpenSmartInput,
                      ),
                      const SizedBox(width: 10),
                      _HeaderIconButton(
                        icon: LucideIcons.divide,
                        color: palette.text,
                        palette: palette,
                        onTap: onOpenSplitBill,
                      ),
                      const SizedBox(width: 10),
                      _HeaderIconButton(
                        icon: LucideIcons.calendar,
                        color: isCalendarOpen ? palette.primary : palette.text,
                        palette: palette,
                        onTap: onToggleCalendar,
                      ),
                      const SizedBox(width: 10),
                      Stack(
                        children: [
                          _HeaderIconButton(
                            icon: LucideIcons.bell,
                            color: palette.text,
                            palette: palette,
                            onTap: onOpenNotifications,
                          ),
                          if (hasUnread)
                            Positioned(
                              top: 9,
                              right: 9,
                              child: Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFF6B6B),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: palette.card,
                                    width: 1,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: palette.card,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: palette.border),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              selectedDate != null
                                  ? 'DAILY BALANCE'
                                  : 'TOTAL BALANCE',
                              style: TextStyle(
                                color: palette.textSecondary,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              formatCurrency(balance, settings.currency),
                              style: TextStyle(
                                color: balance >= 0
                                    ? palette.text
                                    : palette.danger,
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            Text(
                              'This Month: ',
                              style: TextStyle(
                                color: palette.textSecondary,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              formatCurrency(
                                  totalIncome - totalExpense, settings.currency),
                              style: TextStyle(
                                color: (totalIncome - totalExpense) >= 0
                                    ? palette.text
                                    : palette.danger,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Income',
                                style: TextStyle(
                                  color: palette.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                formatCurrency(totalIncome, settings.currency),
                                style: TextStyle(
                                  color: palette.text,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 32,
                          margin: const EdgeInsets.symmetric(horizontal: 16),
                          color: palette.border,
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Expense',
                                style: TextStyle(
                                  color: palette.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                formatCurrency(totalExpense, settings.currency),
                                style: TextStyle(
                                  color: palette.text,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 34,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (final item in const [
                      ('month', 'This Month'),
                      ('7days', 'Last 7 Days'),
                      ('30days', 'Last 30 Days'),
                      ('ytd', 'Year to Date'),
                    ])
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: GestureDetector(
                          onTap: () => onHistoryFilterChange(item.$1),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: historyFilter == item.$1
                                  ? palette.primary
                                  : palette.card,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: historyFilter == item.$1
                                    ? palette.primary
                                    : palette.border,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              item.$2,
                              style: TextStyle(
                                color: historyFilter == item.$1
                                    ? Colors.black
                                    : palette.textSecondary,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (historyFilter == 'month') ...[
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _CircleBtn(
                      icon: LucideIcons.chevronLeft,
                      palette: palette,
                      onTap: () => onHomeFilterDateChange(
                        DateTime(
                            homeFilterDate.year, homeFilterDate.month - 1, 1),
                      ),
                    ),
                    Text(
                      monthYear,
                      style: TextStyle(
                        color: palette.text,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    _CircleBtn(
                      icon: LucideIcons.chevronRight,
                      palette: palette,
                      onTap: () => onHomeFilterDateChange(
                        DateTime(
                            homeFilterDate.year, homeFilterDate.month + 1, 1),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        if (isCalendarOpen)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: CalendarView(
              viewDate: calendarViewDate,
              transactions: transactions,
              selectedSpecificDate: selectedDate,
              onDayClick: onDayClick,
              onMonthChange: onCalendarMonthChange,
              palette: palette,
            ),
          ),
        if (selectedDate != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Filtering: ${DateFormat.yMMMd().format(selectedDate!)}',
                  style: TextStyle(
                    color: palette.primary,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                GestureDetector(
                  onTap: () => onSelectDate(null),
                  child: Text(
                    'Clear',
                    style: TextStyle(
                      color: palette.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final AppPalette palette;
  final VoidCallback onTap;

  const _HeaderIconButton({
    required this.icon,
    required this.color,
    required this.palette,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: palette.card,
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: Icon(icon, size: 20, color: color),
      ),
    );
  }
}

class _CircleBtn extends StatelessWidget {
  final IconData icon;
  final AppPalette palette;
  final VoidCallback onTap;

  const _CircleBtn({
    required this.icon,
    required this.palette,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: palette.card,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 20, color: palette.text),
      ),
    );
  }
}
