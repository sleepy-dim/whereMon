import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../constants/app_constants.dart';
import '../models/types.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

Future<void> showBudgetModal({
  required BuildContext context,
  required List<Category> categories,
  required ValueChanged<Map<String, double>> onBulkUpdateBudgets,
  required CurrencyCode currency,
  required AppPalette palette,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _BudgetModalSheet(
      categories: categories,
      onBulkUpdateBudgets: onBulkUpdateBudgets,
      symbol: currencySymbol(currency),
      palette: palette,
    ),
  );
}

class _BudgetModalSheet extends StatefulWidget {
  final List<Category> categories;
  final ValueChanged<Map<String, double>> onBulkUpdateBudgets;
  final String symbol;
  final AppPalette palette;

  const _BudgetModalSheet({
    required this.categories,
    required this.onBulkUpdateBudgets,
    required this.symbol,
    required this.palette,
  });

  @override
  State<_BudgetModalSheet> createState() => _BudgetModalSheetState();
}

class _BudgetModalSheetState extends State<_BudgetModalSheet> {
  final Map<String, TextEditingController> _controllers = {};

  @override
  void initState() {
    super.initState();
    for (final c in widget.categories) {
      if (c.type == TransactionType.expense && c.enabled) {
        _controllers[c.id] = TextEditingController(
          text: c.budget != null && c.budget! > 0
              ? c.budget!.toStringAsFixed(0)
              : '',
        );
      }
    }
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    final result = <String, double>{};
    for (final entry in _controllers.entries) {
      result[entry.key] = double.tryParse(entry.value.text) ?? 0;
    }
    widget.onBulkUpdateBudgets(result);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final expenseCats = widget.categories
        .where((c) => c.type == TransactionType.expense && c.enabled)
        .toList();

    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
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
                  'Monthly Budgets',
                  style: TextStyle(
                    color: widget.palette.text,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 40),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  'Set a monthly spending limit for your expense categories.',
                  style: TextStyle(
                    color: widget.palette.textSecondary,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 16),
                for (final cat in expenseCats)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(12),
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
                            color: hexToColor(cat.color),
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            getIconData(cat.icon),
                            size: 20,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            cat.name,
                            style: TextStyle(
                              color: widget.palette.text,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: widget.palette.isDark
                                ? Colors.black.withValues(alpha: 0.25)
                                : widget.palette.background,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: widget.palette.border),
                          ),
                          child: Row(
                            children: [
                              Text(
                                widget.symbol,
                                style: TextStyle(
                                    color: widget.palette.textSecondary),
                              ),
                              const SizedBox(width: 4),
                              SizedBox(
                                width: 64,
                                child: TextField(
                                  controller: _controllers[cat.id],
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                          decimal: true),
                                  textAlign: TextAlign.right,
                                  style: TextStyle(
                                    color: widget.palette.text,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  decoration: InputDecoration(
                                    hintText: '0',
                                    hintStyle: TextStyle(
                                        color: widget.palette.textSecondary),
                                    border: InputBorder.none,
                                    isDense: true,
                                    contentPadding: const EdgeInsets.symmetric(
                                        vertical: 8),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: widget.palette.border)),
            ),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: widget.palette.primary,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: const Text(
                  'Done',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
