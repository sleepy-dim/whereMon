import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../constants/app_constants.dart';
import '../models/types.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/transaction_list.dart';

Future<void> showTransactionDetailModal({
  required BuildContext context,
  required Transaction transaction,
  required Category? category,
  required CurrencyCode currency,
  required VoidCallback onEdit,
  required VoidCallback onDelete,
  required AppPalette palette,
}) {
  final dateObj = parseLocalDate(transaction.date);
  final dateFormatted = DateFormat.yMMMd().format(dateObj);
  final isExpense = transaction.type == TransactionType.expense;

  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => Container(
      height: MediaQuery.of(context).size.height * 0.78,
      decoration: BoxDecoration(
        color: palette.background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  icon: Icon(LucideIcons.arrowLeft, color: palette.text),
                ),
                Text(
                  'Details',
                  style: TextStyle(
                    color: palette.text,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 48),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: hexToColor(
                          category?.color ?? '#6b7280', palette.border),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      getIconData(category?.icon ?? 'MoreHorizontal'),
                      size: 32,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    category?.name ?? 'Unknown',
                    style: TextStyle(
                      color: palette.text,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (transaction.note.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      transaction.note,
                      style: TextStyle(
                        color: palette.textSecondary,
                        fontSize: 16,
                      ),
                    ),
                  ],
                  const SizedBox(height: 36),
                  _detailRow(
                    'Type',
                    transaction.type == TransactionType.transfer
                        ? 'Transfer'
                        : (isExpense ? 'Expense' : 'Income'),
                    palette,
                  ),
                  const SizedBox(height: 24),
                  _detailRow(
                    'Amount',
                    formatCurrency(transaction.amount, currency),
                    palette,
                  ),
                  const SizedBox(height: 24),
                  _detailRow('Date', dateFormatted, palette),
                  if (transaction.receiptUri != null &&
                      transaction.receiptUri!.isNotEmpty &&
                      File(transaction.receiptUri!).existsSync()) ...[
                    const SizedBox(height: 24),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.file(
                        File(transaction.receiptUri!),
                        height: 180,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: palette.border)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextButton.icon(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      onEdit();
                    },
                    icon: Icon(LucideIcons.pencil, color: palette.text),
                    label: Text(
                      'Edit',
                      style: TextStyle(
                        color: palette.text,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                Container(width: 1, height: 28, color: palette.border),
                Expanded(
                  child: TextButton.icon(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      onDelete();
                    },
                    icon: Icon(LucideIcons.trash2, color: palette.danger),
                    label: Text(
                      'Delete',
                      style: TextStyle(
                        color: palette.danger,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

Widget _detailRow(String label, String value, AppPalette palette) {
  return Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(label, style: TextStyle(color: palette.textSecondary, fontSize: 16)),
      Text(
        value,
        style: TextStyle(
          color: palette.text,
          fontSize: 16,
          fontWeight: FontWeight.w500,
        ),
      ),
    ],
  );
}

Future<void> showDayDetailModal({
  required BuildContext context,
  required DateTime date,
  required List<Transaction> transactions,
  required List<Category> categories,
  required List<Wallet> wallets,
  required CurrencyCode currency,
  required ValueChanged<Transaction> onView,
  required ValueChanged<Transaction> onEdit,
  required ValueChanged<String> onDelete,
  required AppPalette palette,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => Container(
      height: MediaQuery.of(context).size.height * 0.72,
      decoration: BoxDecoration(
        color: palette.background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: palette.border)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  DateFormat.yMMMMd().format(date),
                  style: TextStyle(
                    color: palette.text,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  icon: Icon(LucideIcons.x, color: palette.text),
                ),
              ],
            ),
          ),
          Expanded(
            child: transactions.isEmpty
                ? Center(
                    child: Text(
                      'No transactions on this day.',
                      style: TextStyle(color: palette.textSecondary),
                    ),
                  )
                : ListView.builder(
                    itemCount: transactions.length,
                    itemBuilder: (_, i) {
                      final t = transactions[i];
                      return TransactionItemWidget(
                        transaction: t,
                        category: categories
                            .where((c) => c.id == t.categoryId)
                            .firstOrNull,
                        wallets: wallets,
                        categories: categories,
                        currency: currency,
                        onView: (tx) {
                          Navigator.of(ctx).pop();
                          onView(tx);
                        },
                        onEdit: (tx) {
                          Navigator.of(ctx).pop();
                          onEdit(tx);
                        },
                        onDelete: onDelete,
                        palette: palette,
                      );
                    },
                  ),
          ),
        ],
      ),
    ),
  );
}
