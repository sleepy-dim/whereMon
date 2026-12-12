import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../models/types.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

Future<void> showDebtModal({
  required BuildContext context,
  required void Function(
    String person,
    double amount,
    String type,
    String? dueDate,
  ) onSave,
  required CurrencyCode currency,
  required AppPalette palette,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _DebtModalSheet(
      onSave: onSave,
      symbol: currencySymbol(currency),
      palette: palette,
    ),
  );
}

class _DebtModalSheet extends StatefulWidget {
  final void Function(
    String person,
    double amount,
    String type,
    String? dueDate,
  ) onSave;
  final String symbol;
  final AppPalette palette;

  const _DebtModalSheet({
    required this.onSave,
    required this.symbol,
    required this.palette,
  });

  @override
  State<_DebtModalSheet> createState() => _DebtModalSheetState();
}

class _DebtModalSheetState extends State<_DebtModalSheet> {
  final _personController = TextEditingController();
  final _amountController = TextEditingController();
  String _type = 'owes_me';
  String? _dueDate;

  @override
  void dispose() {
    _personController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate != null ? parseLocalDate(_dueDate!) : DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _dueDate = formatDateForInput(picked));
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final canSave = _personController.text.trim().isNotEmpty &&
        (double.tryParse(_amountController.text.trim()) ?? 0) > 0;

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
                    'Add Debt Record',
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
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: widget.palette.card,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() => _type = 'owes_me'),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              decoration: BoxDecoration(
                                color: _type == 'owes_me'
                                    ? widget.palette.success
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                'Owes Me',
                                style: TextStyle(
                                  color: _type == 'owes_me'
                                      ? Colors.white
                                      : widget.palette.textSecondary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() => _type = 'i_owe'),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              decoration: BoxDecoration(
                                color: _type == 'i_owe'
                                    ? widget.palette.danger
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                'I Owe',
                                style: TextStyle(
                                  color: _type == 'i_owe'
                                      ? Colors.white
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
                  const SizedBox(height: 20),
                  Text(
                    'PERSON NAME',
                    style: TextStyle(
                        color: widget.palette.textSecondary, fontSize: 12),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _personController,
                    onChanged: (_) => setState(() {}),
                    style: TextStyle(color: widget.palette.text, fontSize: 16),
                    decoration: InputDecoration(
                      hintText: 'e.g. John Doe',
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
                    'AMOUNT',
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
                            controller: _amountController,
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
                    'DUE DATE',
                    style: TextStyle(
                        color: widget.palette.textSecondary, fontSize: 12),
                  ),
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: _pickDate,
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: widget.palette.card,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(LucideIcons.calendar,
                              size: 20, color: widget.palette.primary),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _dueDate ?? 'Select Date (Optional)',
                              style: TextStyle(
                                color: widget.palette.text,
                                fontSize: 16,
                              ),
                            ),
                          ),
                          if (_dueDate != null)
                            GestureDetector(
                              onTap: () => setState(() => _dueDate = null),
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
                      onPressed: canSave
                          ? () {
                              widget.onSave(
                                _personController.text.trim(),
                                double.parse(_amountController.text.trim()),
                                _type,
                                _dueDate,
                              );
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
                        'Save Record',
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

Future<void> showPayDebtModal({
  required BuildContext context,
  required Debt debt,
  required void Function(String id, double amount, bool syncWallet) onSave,
  required ValueChanged<String> onDelete,
  required ValueChanged<String> onForceComplete,
  required void Function(
    String id, {
    double? amount,
    String? dueDate,
    bool? reminderEnabled,
  }) onEdit,
  required CurrencyCode currency,
  required AppPalette palette,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _PayDebtSheet(
      debt: debt,
      onSave: onSave,
      onDelete: onDelete,
      onForceComplete: onForceComplete,
      onEdit: onEdit,
      symbol: currencySymbol(currency),
      palette: palette,
    ),
  );
}

class _PayDebtSheet extends StatefulWidget {
  final Debt debt;
  final void Function(String id, double amount, bool syncWallet) onSave;
  final ValueChanged<String> onDelete;
  final ValueChanged<String> onForceComplete;
  final void Function(
    String id, {
    double? amount,
    String? dueDate,
    bool? reminderEnabled,
  }) onEdit;
  final String symbol;
  final AppPalette palette;

  const _PayDebtSheet({
    required this.debt,
    required this.onSave,
    required this.onDelete,
    required this.onForceComplete,
    required this.onEdit,
    required this.symbol,
    required this.palette,
  });

  @override
  State<_PayDebtSheet> createState() => _PayDebtSheetState();
}

class _PayDebtSheetState extends State<_PayDebtSheet> {
  final _amountController = TextEditingController();
  late final TextEditingController _editAmountController;
  String? _editDate;
  bool _isEditing = false;
  bool _syncWallet = false;
  late bool _reminderEnabled;

  @override
  void initState() {
    super.initState();
    _editAmountController =
        TextEditingController(text: widget.debt.amount.toStringAsFixed(0));
    _editDate = widget.debt.dueDate;
    _reminderEnabled = widget.debt.reminderEnabled;
  }

  @override
  void dispose() {
    _amountController.dispose();
    _editAmountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isOwesMe = widget.debt.type == 'owes_me';
    final remaining = widget.debt.amount - widget.debt.paidAmount;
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
                    isOwesMe ? 'Receive Payment' : 'Repay Debt',
                    style: TextStyle(
                      color: widget.palette.text,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Row(
                    children: [
                      IconButton(
                        onPressed: () =>
                            setState(() => _isEditing = !_isEditing),
                        icon: Icon(
                          LucideIcons.pencil,
                          size: 18,
                          color: _isEditing
                              ? widget.palette.primary
                              : widget.palette.textSecondary,
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          widget.onDelete(widget.debt.id);
                          Navigator.of(context).pop();
                        },
                        icon: Icon(LucideIcons.trash2,
                            size: 18, color: widget.palette.danger),
                      ),
                    ],
                  ),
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
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: isOwesMe
                                    ? widget.palette.success
                                    : widget.palette.danger,
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: const Icon(LucideIcons.creditCard,
                                  size: 20, color: Colors.white),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                widget.debt.person,
                                style: TextStyle(
                                  color: widget.palette.text,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                children: [
                                  Text(
                                    'Remaining',
                                    style: TextStyle(
                                      color: widget.palette.textSecondary,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${widget.symbol}${remaining.toStringAsFixed(0)}',
                                    style: TextStyle(
                                      color: isOwesMe
                                          ? widget.palette.success
                                          : widget.palette.danger,
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              width: 1,
                              height: 36,
                              color: widget.palette.border,
                            ),
                            Expanded(
                              child: Column(
                                children: [
                                  Text(
                                    'Total Loan',
                                    style: TextStyle(
                                      color: widget.palette.textSecondary,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${widget.symbol}${widget.debt.amount.toStringAsFixed(0)}',
                                    style: TextStyle(
                                      color: widget.palette.text,
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        if (widget.debt.dueDate != null) ...[
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(LucideIcons.calendar,
                                  size: 14,
                                  color: widget.palette.textSecondary),
                              const SizedBox(width: 6),
                              Text(
                                'Due: ${widget.debt.dueDate}',
                                style: TextStyle(
                                  color: widget.palette.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_isEditing) ...[
                    TextField(
                      controller: _editAmountController,
                      keyboardType: const TextInputType.numberWithOptions(
                          decimal: true),
                      style: TextStyle(color: widget.palette.text),
                      decoration: InputDecoration(
                        labelText: 'Total Amount',
                        filled: true,
                        fillColor: widget.palette.card,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () {
                        final val =
                            double.tryParse(_editAmountController.text);
                        if (val != null && val > 0) {
                          widget.onEdit(
                            widget.debt.id,
                            amount: val,
                            dueDate: _editDate,
                          );
                          setState(() => _isEditing = false);
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: widget.palette.primary,
                        foregroundColor: Colors.black,
                      ),
                      child: const Text('Update Debt'),
                    ),
                  ] else ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Reminders',
                          style: TextStyle(color: widget.palette.text),
                        ),
                        Switch(
                          value: _reminderEnabled,
                          onChanged: (v) {
                            setState(() => _reminderEnabled = v);
                            widget.onEdit(widget.debt.id, reminderEnabled: v);
                          },
                          activeThumbColor: Colors.white,
                          activeTrackColor: widget.palette.primary,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              widget.onSave(
                                  widget.debt.id, remaining, _syncWallet);
                              Navigator.of(context).pop();
                            },
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(color: widget.palette.border),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            child: Text(
                              'Full (${widget.symbol}${remaining.toStringAsFixed(0)})',
                              style: TextStyle(color: widget.palette.primary),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              widget.onForceComplete(widget.debt.id);
                              Navigator.of(context).pop();
                            },
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(color: widget.palette.success),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            child: Text(
                              'Mark Settled',
                              style: TextStyle(color: widget.palette.success),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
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
                              keyboardType:
                                  const TextInputType.numberWithOptions(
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
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Sync with Wallet',
                          style: TextStyle(color: widget.palette.text),
                        ),
                        Switch(
                          value: _syncWallet,
                          onChanged: (v) => setState(() => _syncWallet = v),
                          activeThumbColor: Colors.white,
                          activeTrackColor: widget.palette.primary,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed:
                            (double.tryParse(_amountController.text) ?? 0) > 0
                                ? () {
                                    widget.onSave(
                                      widget.debt.id,
                                      double.parse(_amountController.text),
                                      _syncWallet,
                                    );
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
                        child: Text(
                          isOwesMe ? 'Record Payment' : 'Record Repayment',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
