import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../constants/app_constants.dart';
import '../models/types.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

Future<void> showSubscriptionModal({
  required BuildContext context,
  required List<RecurringProfile> profiles,
  required List<Category> categories,
  required CurrencyCode currency,
  required ValueChanged<String> onDelete,
  required ValueChanged<RecurringProfile> onEdit,
  required ValueChanged<TransactionType> onAdd,
  required AppPalette palette,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _SubscriptionSheet(
      profiles: profiles,
      categories: categories,
      currency: currency,
      onDelete: onDelete,
      onEdit: onEdit,
      onAdd: onAdd,
      palette: palette,
    ),
  );
}

class _SubscriptionSheet extends StatefulWidget {
  final List<RecurringProfile> profiles;
  final List<Category> categories;
  final CurrencyCode currency;
  final ValueChanged<String> onDelete;
  final ValueChanged<RecurringProfile> onEdit;
  final ValueChanged<TransactionType> onAdd;
  final AppPalette palette;

  const _SubscriptionSheet({
    required this.profiles,
    required this.categories,
    required this.currency,
    required this.onDelete,
    required this.onEdit,
    required this.onAdd,
    required this.palette,
  });

  @override
  State<_SubscriptionSheet> createState() => _SubscriptionSheetState();
}

class _SubscriptionSheetState extends State<_SubscriptionSheet> {
  String _activeTab = 'expense'; // 'expense' | 'income' | 'upcoming'

  int _daysUntil(String dateStr) {
    final next = parseLocalDate(dateStr);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return next.difference(today).inDays;
  }

  List<({RecurringProfile profile, DateTime date})> _upcomingEvents() {
    final events = <({RecurringProfile profile, DateTime date})>[];
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final limit = today.add(const Duration(days: 30));

    for (final p in widget.profiles) {
      var curr = parseLocalDate(p.nextDueDate);
      int guard = 0;
      while (!curr.isAfter(limit) && guard < 100) {
        if (!curr.isBefore(today)) {
          events.add((profile: p, date: curr));
        }
        curr = calculateNextDueDate(curr, p.frequency);
        guard++;
      }
    }
    events.sort((a, b) => a.date.compareTo(b.date));
    return events;
  }

  @override
  Widget build(BuildContext context) {
    final filtered = widget.profiles
        .where((p) =>
            (_activeTab == 'expense' && p.type == TransactionType.expense) ||
            (_activeTab == 'income' && p.type == TransactionType.income))
        .toList();

    final monthlyTotal = filtered.fold(0.0, (acc, p) {
      var amt = p.amount;
      if (p.frequency == RecurrenceFrequency.weekly) amt *= 4;
      if (p.frequency == RecurrenceFrequency.daily) amt *= 30;
      if (p.frequency == RecurrenceFrequency.yearly) amt /= 12;
      return acc + amt;
    });

    final upcoming = _activeTab == 'upcoming' ? _upcomingEvents() : const [];

    return Container(
      height: MediaQuery.of(context).size.height * 0.88,
      decoration: BoxDecoration(
        color: widget.palette.background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: widget.palette.border)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: widget.palette.border,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(LucideIcons.x,
                        size: 20, color: widget.palette.text),
                  ),
                ),
                Text(
                  'Recurring Payments',
                  style: TextStyle(
                    color: widget.palette.text,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    Navigator.of(context).pop();
                    widget.onAdd(_activeTab == 'income'
                        ? TransactionType.income
                        : TransactionType.expense);
                  },
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: widget.palette.primary,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: const Icon(LucideIcons.plus,
                        color: Colors.black, size: 22),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                for (final t in const [
                  ('expense', 'Expenses'),
                  ('income', 'Income'),
                  ('upcoming', 'Upcoming'),
                ])
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _activeTab = t.$1),
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: _activeTab == t.$1
                              ? (widget.palette.isDark
                                  ? const Color(0xFF333333)
                                  : const Color(0xFFE0E0E0))
                              : widget.palette.card,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: _activeTab == t.$1
                                ? widget.palette.primary
                                : Colors.transparent,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          t.$2,
                          style: TextStyle(
                            color: _activeTab == t.$1
                                ? widget.palette.primary
                                : widget.palette.textSecondary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (_activeTab != 'upcoming')
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: widget.palette.card,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  Text(
                    'MONTHLY ${_activeTab == 'expense' ? 'COMMITMENT' : 'INCOME'}',
                    style: TextStyle(
                      color: widget.palette.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${formatCurrency(monthlyTotal, widget.currency)}/mo',
                    style: TextStyle(
                      color: _activeTab == 'expense'
                          ? widget.palette.danger
                          : widget.palette.success,
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: _activeTab == 'upcoming'
                  ? (upcoming.isEmpty
                      ? [
                          Padding(
                            padding: const EdgeInsets.only(top: 40),
                            child: Column(
                              children: [
                                Text(
                                  'No upcoming bills.',
                                  style: TextStyle(
                                    color: widget.palette.text,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Your schedule is clear for the next 30 days.',
                                  style: TextStyle(
                                      color: widget.palette.textSecondary),
                                ),
                              ],
                            ),
                          ),
                        ]
                      : upcoming.map((evt) {
                          final cat = widget.categories
                              .where((c) => c.id == evt.profile.categoryId)
                              .firstOrNull;
                          return _subCard(
                            cat: cat,
                            title: evt.profile.note.isNotEmpty
                                ? evt.profile.note
                                : (cat?.name ?? 'Recurring'),
                            subtitle:
                                '${DateFormat.MMMEd().format(evt.date)} • ${evt.profile.frequency.name}',
                            amount: evt.profile.amount,
                            isExpense:
                                evt.profile.type == TransactionType.expense,
                            onTap: () {
                              Navigator.of(context).pop();
                              widget.onEdit(evt.profile);
                            },
                          );
                        }).toList())
                  : (filtered.isEmpty
                      ? [
                          Padding(
                            padding: const EdgeInsets.only(top: 40),
                            child: Column(
                              children: [
                                Text(
                                  'No recurring ${_activeTab}s.',
                                  style: TextStyle(
                                    color: widget.palette.text,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Tap + to add one.',
                                  style: TextStyle(
                                      color: widget.palette.textSecondary),
                                ),
                              ],
                            ),
                          ),
                        ]
                      : filtered.map((sub) {
                          final cat = widget.categories
                              .where((c) => c.id == sub.categoryId)
                              .firstOrNull;
                          final days = _daysUntil(sub.nextDueDate);
                          final dueText = days == 0
                              ? 'Due Today'
                              : (days < 0 ? 'Overdue' : 'in $days days');
                          return _subCard(
                            cat: cat,
                            title: sub.note.isNotEmpty
                                ? sub.note
                                : (cat?.name ?? 'Recurring'),
                            subtitle: '${sub.frequency.name} • $dueText',
                            amount: sub.amount,
                            isExpense: sub.type == TransactionType.expense,
                            onTap: () {
                              Navigator.of(context).pop();
                              widget.onEdit(sub);
                            },
                            onDelete: () => widget.onDelete(sub.id),
                          );
                        }).toList()),
            ),
          ),
        ],
      ),
    );
  }

  Widget _subCard({
    required Category? cat,
    required String title,
    required String subtitle,
    required double amount,
    required bool isExpense,
    required VoidCallback onTap,
    VoidCallback? onDelete,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: widget.palette.card,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: hexToColor(cat?.color ?? '#6b7280', widget.palette.border),
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: Icon(
                getIconData(cat?.icon ?? 'MoreHorizontal'),
                size: 20,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: widget.palette.text,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: widget.palette.textSecondary,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              '${isExpense ? '-' : '+'}${formatCurrency(amount, widget.currency)}',
              style: TextStyle(
                color: isExpense
                    ? widget.palette.danger
                    : widget.palette.success,
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
            if (onDelete != null) ...[
              const SizedBox(width: 8),
              IconButton(
                onPressed: onDelete,
                icon: Icon(LucideIcons.trash2,
                    size: 16, color: widget.palette.danger),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
