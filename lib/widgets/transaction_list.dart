import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../constants/app_constants.dart';
import '../models/types.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

class TransactionItemWidget extends StatelessWidget {
  final Transaction transaction;
  final Category? category;
  final List<Wallet> wallets;
  final List<Category> categories;
  final CurrencyCode currency;
  final ValueChanged<Transaction> onView;
  final ValueChanged<Transaction> onEdit;
  final ValueChanged<String> onDelete;
  final AppPalette palette;

  const TransactionItemWidget({
    super.key,
    required this.transaction,
    required this.category,
    required this.wallets,
    required this.categories,
    required this.currency,
    required this.onView,
    required this.onEdit,
    required this.onDelete,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    final isOther = category?.id == 'other';
    String displayName = category?.name ?? 'Unknown';
    String iconName = category?.icon ?? 'MoreHorizontal';
    Color iconBgColor =
        hexToColor(category?.color ?? '#6b7280', palette.textSecondary);

    if (transaction.categoryId == 'system_goal_deposit') {
      displayName = 'Savings Set Aside';
      iconName = 'TrendingUp';
      iconBgColor = const Color(0xFF4ECDC4);
    } else if (transaction.categoryId == 'system_debt_balance') {
      displayName = transaction.type == TransactionType.income
          ? 'Debt Recovered'
          : 'Debt Repayment';
      iconName = 'CreditCard';
      iconBgColor = transaction.type == TransactionType.income
          ? palette.success
          : palette.danger;
    } else if (transaction.type == TransactionType.transfer) {
      final fromW = wallets
              .where((w) => w.id == transaction.walletId)
              .firstOrNull
              ?.name ??
          'Wallet';
      final toW = wallets
              .where((w) => w.id == transaction.transferWalletId)
              .firstOrNull
              ?.name ??
          'Wallet';
      displayName = 'Transfer from $fromW to $toW';
      iconBgColor = palette.primary;
      iconName = 'ArrowRightLeft';
    } else if (isOther && transaction.note.isNotEmpty) {
      displayName = transaction.note;
      iconBgColor = stringToColor(
        transaction.note.trim().toLowerCase(),
        category?.color ?? '#6b7280',
        categories,
      );
    }

    final displayNote =
        (isOther || transaction.type == TransactionType.transfer)
            ? ''
            : transaction.note;

    return Dismissible(
      key: ValueKey('tx-${transaction.id}'),
      background: Container(
        color: const Color(0xFFFF9F43),
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: const Icon(LucideIcons.pencil, color: Colors.white, size: 20),
      ),
      secondaryBackground: Container(
        color: const Color(0xFFFF6B6B),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: const Icon(LucideIcons.trash2, color: Colors.white, size: 20),
      ),
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          onEdit(transaction);
          return false;
        }
        return true;
      },
      onDismissed: (_) => onDelete(transaction.id),
      child: InkWell(
        onTap: () => onView(transaction),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: palette.card,
            border: Border(bottom: BorderSide(color: palette.border)),
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: iconBgColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Icon(getIconData(iconName), size: 16, color: Colors.white),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: palette.text,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        if (transaction.recurringId != null) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 4, vertical: 1),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFD700),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'R',
                              style: TextStyle(
                                fontSize: 8,
                                color: Colors.black,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                        if (transaction.receiptUri != null &&
                            transaction.receiptUri!.isNotEmpty) ...[
                          const SizedBox(width: 6),
                          Icon(
                            LucideIcons.paperclip,
                            size: 12,
                            color: palette.textSecondary,
                          ),
                        ],
                      ],
                    ),
                    if (displayNote.isNotEmpty)
                      Text(
                        displayNote,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: palette.textSecondary,
                          fontSize: 11,
                        ),
                      ),
                    if (isOther)
                      Text(
                        'Custom Item',
                        style: TextStyle(
                          color: palette.textSecondary,
                          fontSize: 11,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${transaction.type == TransactionType.income ? '+' : '-'}${formatCurrency(transaction.amount, currency)}',
                style: TextStyle(
                  color: transaction.type == TransactionType.income
                      ? palette.success
                      : palette.danger,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class TransactionList extends StatefulWidget {
  final List<DailyGroup> groupedTransactions;
  final List<Category> categories;
  final List<Wallet> wallets;
  final CurrencyCode currency;
  final ValueChanged<Transaction> onView;
  final ValueChanged<Transaction> onEdit;
  final ValueChanged<String> onDelete;
  final Widget? listHeader;
  final AppPalette palette;

  const TransactionList({
    super.key,
    required this.groupedTransactions,
    required this.categories,
    required this.wallets,
    required this.currency,
    required this.onView,
    required this.onEdit,
    required this.onDelete,
    this.listHeader,
    required this.palette,
  });

  @override
  State<TransactionList> createState() => _TransactionListState();
}

class _TransactionListState extends State<TransactionList> {
  String? _selectedTag;

  @override
  Widget build(BuildContext context) {
    final tagSet = <String>{};
    final tagRegex = RegExp(r'#[\w-]+');
    for (final group in widget.groupedTransactions) {
      for (final t in group.data) {
        for (final match in tagRegex.allMatches(t.note)) {
          tagSet.add(match.group(0)!);
        }
      }
    }
    final allTags = tagSet.toList()..sort();

    final filteredGroups = _selectedTag == null
        ? widget.groupedTransactions
        : widget.groupedTransactions
            .map((g) => DailyGroup(
                  date: g.date,
                  data: g.data
                      .where((t) => t.note.contains(_selectedTag!))
                      .toList(),
                  totalExpense: g.totalExpense,
                  totalIncome: g.totalIncome,
                ))
            .where((g) => g.data.isNotEmpty)
            .toList();

    return ListView(
      padding: const EdgeInsets.only(bottom: 100),
      children: [
        if (widget.listHeader != null) widget.listHeader!,
        if (allTags.isNotEmpty)
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                GestureDetector(
                  onTap: () => setState(() => _selectedTag = null),
                  child: Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: _selectedTag == null
                          ? (widget.palette.isDark
                              ? const Color(0xFF333333)
                              : const Color(0xFFE0E0E0))
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      'All',
                      style: TextStyle(
                        color: _selectedTag == null
                            ? widget.palette.text
                            : widget.palette.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                for (final tag in allTags)
                  GestureDetector(
                    onTap: () => setState(() =>
                        _selectedTag = _selectedTag == tag ? null : tag),
                    child: Container(
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: _selectedTag == tag
                            ? widget.palette.primary
                            : (widget.palette.isDark
                                ? const Color(0xFF222222)
                                : const Color(0xFFF0F0F0)),
                        borderRadius: BorderRadius.circular(14),
                        border: _selectedTag == tag
                            ? null
                            : Border.all(color: widget.palette.border),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            LucideIcons.hash,
                            size: 12,
                            color: _selectedTag == tag
                                ? Colors.black
                                : widget.palette.textSecondary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            tag.substring(1),
                            style: TextStyle(
                              color: _selectedTag == tag
                                  ? Colors.black
                                  : widget.palette.textSecondary,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        if (filteredGroups.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 40),
            child: Column(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: widget.palette.isDark
                        ? Colors.white.withValues(alpha: 0.05)
                        : Colors.black.withValues(alpha: 0.05),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    LucideIcons.wallet,
                    size: 24,
                    color: widget.palette.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  _selectedTag != null
                      ? 'No matches for $_selectedTag'
                      : 'No transactions found.',
                  style: TextStyle(color: widget.palette.textSecondary),
                ),
              ],
            ),
          )
        else
          for (final group in filteredGroups) ...[
            _SectionHeader(
              group: group,
              currency: widget.currency,
              palette: widget.palette,
            ),
            for (final item in group.data)
              TransactionItemWidget(
                transaction: item,
                category: widget.categories
                    .where((c) => c.id == item.categoryId)
                    .firstOrNull,
                wallets: widget.wallets,
                categories: widget.categories,
                currency: widget.currency,
                onView: widget.onView,
                onEdit: widget.onEdit,
                onDelete: widget.onDelete,
                palette: widget.palette,
              ),
          ],
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final DailyGroup group;
  final CurrencyCode currency;
  final AppPalette palette;

  const _SectionHeader({
    required this.group,
    required this.currency,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    final dt = parseLocalDate(group.date);
    final dayLabel = DateFormat.E().format(dt);

    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
        border: Border(bottom: BorderSide(color: palette.border)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Text(
                '${dt.day}',
                style: TextStyle(
                  color: palette.textSecondary,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: palette.isDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : Colors.black.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  dayLabel,
                  style: TextStyle(
                    color: palette.textSecondary,
                    fontSize: 10,
                  ),
                ),
              ),
            ],
          ),
          Row(
            children: [
              if (group.totalIncome > 0)
                Text(
                  '+${formatCurrency(group.totalIncome, currency)}',
                  style: TextStyle(color: palette.success, fontSize: 12),
                ),
              if (group.totalExpense > 0) ...[
                const SizedBox(width: 8),
                Text(
                  '-${formatCurrency(group.totalExpense, currency)}',
                  style: TextStyle(color: palette.danger, fontSize: 12),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
