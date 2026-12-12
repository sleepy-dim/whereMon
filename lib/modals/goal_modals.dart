import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../models/types.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

Future<void> showGoalModal({
  required BuildContext context,
  required void Function(String name, double target, String? targetDate) onSave,
  required CurrencyCode currency,
  required AppPalette palette,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _GoalModalSheet(
      onSave: onSave,
      symbol: currencySymbol(currency),
      palette: palette,
    ),
  );
}

class _GoalModalSheet extends StatefulWidget {
  final void Function(String name, double target, String? targetDate) onSave;
  final String symbol;
  final AppPalette palette;

  const _GoalModalSheet({
    required this.onSave,
    required this.symbol,
    required this.palette,
  });

  @override
  State<_GoalModalSheet> createState() => _GoalModalSheetState();
}

class _GoalModalSheetState extends State<_GoalModalSheet> {
  final _nameController = TextEditingController();
  final _targetController = TextEditingController();
  String? _targetDate;

  @override
  void dispose() {
    _nameController.dispose();
    _targetController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final initial =
        _targetDate != null ? parseLocalDate(_targetDate!) : DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _targetDate = formatDateForInput(picked));
    }
  }

  void _submit() {
    final name = _nameController.text.trim();
    final target = double.tryParse(_targetController.text.trim()) ?? 0;
    if (name.isEmpty || target <= 0) return;
    widget.onSave(name, target, _targetDate);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final canSave = _nameController.text.trim().isNotEmpty &&
        (double.tryParse(_targetController.text.trim()) ?? 0) > 0;

    return Container(
      padding: EdgeInsets.only(bottom: bottomInset),
      decoration: BoxDecoration(
        color: widget.palette.background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border:
                    Border(bottom: BorderSide(color: widget.palette.border)),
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
                          size: 20, color: widget.palette.textSecondary),
                    ),
                  ),
                  Text(
                    'Add Savings Goal',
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
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'GOAL NAME',
                    style: TextStyle(
                        color: widget.palette.textSecondary, fontSize: 12),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _nameController,
                    onChanged: (_) => setState(() {}),
                    style: TextStyle(
                      color: widget.palette.text,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                    decoration: InputDecoration(
                      hintText: 'e.g. New Laptop',
                      hintStyle: TextStyle(color: widget.palette.textSecondary),
                      filled: true,
                      fillColor: widget.palette.card,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'TARGET AMOUNT',
                    style: TextStyle(
                        color: widget.palette.textSecondary, fontSize: 12),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: widget.palette.card,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Text(
                          widget.symbol,
                          style: TextStyle(
                            color: widget.palette.textSecondary,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _targetController,
                            onChanged: (_) => setState(() {}),
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            style: TextStyle(
                              color: widget.palette.text,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                            decoration: InputDecoration(
                              hintText: '0',
                              hintStyle: TextStyle(
                                  color: widget.palette.textSecondary),
                              border: InputBorder.none,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'TARGET DATE (OPTIONAL)',
                    style: TextStyle(
                        color: widget.palette.textSecondary, fontSize: 12),
                  ),
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: _pickDate,
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: widget.palette.card,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(LucideIcons.calendar,
                              size: 18, color: widget.palette.textSecondary),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _targetDate != null
                                  ? DateFormat.yMMMd()
                                      .format(parseLocalDate(_targetDate!))
                                  : 'No deadline',
                              style: TextStyle(
                                color: _targetDate != null
                                    ? widget.palette.text
                                    : widget.palette.textSecondary,
                                fontSize: 15,
                              ),
                            ),
                          ),
                          if (_targetDate != null)
                            GestureDetector(
                              onTap: () => setState(() => _targetDate = null),
                              child: Icon(LucideIcons.x,
                                  size: 16,
                                  color: widget.palette.textSecondary),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: canSave ? _submit : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: widget.palette.primary,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: const Text(
                        'Create Goal',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16),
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
}

Future<void> showAddSavingsModal({
  required BuildContext context,
  required SavingsGoal goal,
  required void Function(String id, double amount, bool syncWallet) onSave,
  required CurrencyCode currency,
  required AppPalette palette,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _AddSavingsSheet(
      goal: goal,
      onSave: onSave,
      symbol: currencySymbol(currency),
      palette: palette,
    ),
  );
}

class _AddSavingsSheet extends StatefulWidget {
  final SavingsGoal goal;
  final void Function(String id, double amount, bool syncWallet) onSave;
  final String symbol;
  final AppPalette palette;

  const _AddSavingsSheet({
    required this.goal,
    required this.onSave,
    required this.symbol,
    required this.palette,
  });

  @override
  State<_AddSavingsSheet> createState() => _AddSavingsSheetState();
}

class _AddSavingsSheetState extends State<_AddSavingsSheet> {
  final _amountController = TextEditingController();
  bool _syncWallet = false;

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  List<int> _presets() {
    final remaining = widget.goal.targetAmount - widget.goal.currentAmount;
    if (remaining <= 100) return [10, 25, 50];
    if (remaining <= 500) return [50, 100, 250];
    if (remaining <= 1000) return [100, 250, 500];
    if (remaining <= 5000) return [500, 1000, 2500];
    return [1000, 2500, 5000];
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      padding: EdgeInsets.only(bottom: bottomInset),
      decoration: BoxDecoration(
        color: widget.palette.background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border:
                    Border(bottom: BorderSide(color: widget.palette.border)),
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
                    'Add to Savings',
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
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: widget.palette.card,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: hexToColor(widget.goal.color),
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: const Icon(LucideIcons.trendingUp,
                              color: Colors.white),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.goal.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: widget.palette.text,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                'Target: ${widget.symbol}${widget.goal.targetAmount.toStringAsFixed(0)}',
                                style: TextStyle(
                                  color: widget.palette.textSecondary,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'QUICK ADD',
                    style: TextStyle(
                        color: widget.palette.textSecondary, fontSize: 12),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: _presets().map((val) {
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: OutlinedButton(
                            onPressed: () {
                              widget.onSave(
                                  widget.goal.id, val.toDouble(), _syncWallet);
                              Navigator.of(context).pop();
                            },
                            style: OutlinedButton.styleFrom(
                              backgroundColor: widget.palette.card,
                              side: BorderSide(color: widget.palette.border),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: Text(
                              '+${widget.symbol}$val',
                              style: TextStyle(
                                color: widget.palette.primary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'CUSTOM AMOUNT',
                    style: TextStyle(
                        color: widget.palette.textSecondary, fontSize: 12),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: widget.palette.card,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Text(
                          widget.symbol,
                          style: TextStyle(
                            color: widget.palette.textSecondary,
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _amountController,
                            onChanged: (_) => setState(() {}),
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            style: TextStyle(
                              color: widget.palette.text,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                            decoration: InputDecoration(
                              hintText: '0',
                              hintStyle: TextStyle(
                                  color: widget.palette.textSecondary),
                              border: InputBorder.none,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Sync with Wallet',
                            style: TextStyle(
                                color: widget.palette.text, fontSize: 14),
                          ),
                          Text(
                            'Auto-add an expense transaction',
                            style: TextStyle(
                              color: widget.palette.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      Switch(
                        value: _syncWallet,
                        onChanged: (v) => setState(() => _syncWallet = v),
                        activeThumbColor: Colors.white,
                        activeTrackColor: widget.palette.primary,
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed:
                          (double.tryParse(_amountController.text) ?? 0) > 0
                              ? () {
                                  final val =
                                      double.parse(_amountController.text);
                                  widget.onSave(
                                      widget.goal.id, val, _syncWallet);
                                  Navigator.of(context).pop();
                                }
                              : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: widget.palette.primary,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: const Text(
                        'Add Funds',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16),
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
}
