import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../models/types.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

class CalendarView extends StatelessWidget {
  final DateTime viewDate;
  final List<Transaction> transactions;
  final DateTime? selectedSpecificDate;
  final ValueChanged<DateTime> onDayClick;
  final ValueChanged<DateTime> onMonthChange;
  final AppPalette palette;

  const CalendarView({
    super.key,
    required this.viewDate,
    required this.transactions,
    required this.selectedSpecificDate,
    required this.onDayClick,
    required this.onMonthChange,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    final firstOfMonth = DateTime(viewDate.year, viewDate.month, 1);
    final daysInMonth = DateTime(viewDate.year, viewDate.month + 1, 0).day;
    final startWeekday = firstOfMonth.weekday % 7; // Sunday = 0 .. Saturday = 6

    final dailyTotals = <String, ({double inc, double exp})>{};
    for (final t in transactions) {
      final prev = dailyTotals[t.date] ?? (inc: 0.0, exp: 0.0);
      if (t.type == TransactionType.income) {
        dailyTotals[t.date] = (inc: prev.inc + t.amount, exp: prev.exp);
      } else {
        dailyTotals[t.date] = (inc: prev.inc, exp: prev.exp + t.amount);
      }
    }

    final todayStr = formatDateForInput(DateTime.now());
    final selectedStr =
        selectedSpecificDate != null ? formatDateForInput(selectedSpecificDate!) : null;
    const weekdays = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

    final cells = <Widget>[];
    for (int i = 0; i < startWeekday; i++) {
      cells.add(const SizedBox.shrink());
    }
    for (int day = 1; day <= daysInMonth; day++) {
      final date = DateTime(viewDate.year, viewDate.month, day);
      final dateStr = formatDateForInput(date);
      final totals = dailyTotals[dateStr];
      final inc = totals?.inc ?? 0;
      final exp = totals?.exp ?? 0;
      final isSelected = selectedStr == dateStr;
      final isToday = todayStr == dateStr;

      Color bgColor = Colors.transparent;
      Color textColor = palette.text;
      if (isSelected) {
        bgColor = palette.primary;
        textColor = Colors.black;
      } else if (exp > 300) {
        bgColor = palette.danger.withValues(alpha: 0.32);
        textColor = palette.danger;
      } else if (inc > 500) {
        bgColor = palette.success.withValues(alpha: 0.32);
        textColor = palette.success;
      } else if (exp > 0) {
        bgColor = palette.danger.withValues(alpha: 0.14);
      } else if (inc > 0) {
        bgColor = palette.success.withValues(alpha: 0.14);
      }

      cells.add(
        GestureDetector(
          onTap: () => onDayClick(date),
          child: Container(
            margin: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(8),
              border: isToday && !isSelected
                  ? Border.all(color: palette.primary, width: 1.2)
                  : null,
            ),
            alignment: Alignment.center,
            child: Text(
              '$day',
              style: TextStyle(
                color: isToday && !isSelected ? palette.primary : textColor,
                fontSize: 13,
                fontWeight: (exp > 0 || inc > 0 || isSelected || isToday)
                    ? FontWeight.bold
                    : FontWeight.w500,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                onPressed: () => onMonthChange(
                  DateTime(viewDate.year, viewDate.month - 1, 1),
                ),
                icon: Icon(LucideIcons.chevronLeft, color: palette.text, size: 18),
              ),
              Text(
                DateFormat.yMMMM().format(viewDate),
                style: TextStyle(
                  color: palette.text,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              IconButton(
                onPressed: () => onMonthChange(
                  DateTime(viewDate.year, viewDate.month + 1, 1),
                ),
                icon: Icon(LucideIcons.chevronRight, color: palette.text, size: 18),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: weekdays
                .map(
                  (w) => Expanded(
                    child: Center(
                      child: Text(
                        w,
                        style: TextStyle(
                          color: palette.textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 6),
          GridView.count(
            crossAxisCount: 7,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 1.15,
            children: cells,
          ),
        ],
      ),
    );
  }
}
