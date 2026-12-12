import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../models/types.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

Future<void> showSplitBillModal({
  required BuildContext context,
  required CurrencyCode currency,
  required Future<String> Function({
    required double amount,
    required String note,
    bool createDebt,
    List<String> debtors,
  }) onSaveShare,
  required AppPalette palette,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _SplitBillSheet(
      currency: currency,
      onSaveShare: onSaveShare,
      palette: palette,
    ),
  );
}

class _SplitBillSheet extends StatefulWidget {
  final CurrencyCode currency;
  final Future<String> Function({
    required double amount,
    required String note,
    bool createDebt,
    List<String> debtors,
  }) onSaveShare;
  final AppPalette palette;

  const _SplitBillSheet({
    required this.currency,
    required this.onSaveShare,
    required this.palette,
  });

  @override
  State<_SplitBillSheet> createState() => _SplitBillSheetState();
}

class _SplitBillSheetState extends State<_SplitBillSheet> {
  final _billController = TextEditingController();
  final _tipController = TextEditingController(text: '15');
  int _people = 2;
  bool _addToDebt = false;
  final List<TextEditingController> _debtorControllers = [
    TextEditingController()
  ];

  @override
  void dispose() {
    _billController.dispose();
    _tipController.dispose();
    for (final c in _debtorControllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _syncDebtorsCount() {
    final target = (_people - 1).clamp(1, 20);
    while (_debtorControllers.length < target) {
      _debtorControllers.add(TextEditingController());
    }
    while (_debtorControllers.length > target) {
      _debtorControllers.removeLast().dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final bill = double.tryParse(_billController.text) ?? 0;
    final tipPct = double.tryParse(_tipController.text) ?? 0;
    final total = bill + (bill * (tipPct / 100));
    final perPerson = _people > 0 ? total / _people : total;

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
                  'Split Bill',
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
                  'BILL AMOUNT',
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
                      Icon(LucideIcons.dollarSign,
                          size: 20, color: widget.palette.primary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _billController,
                          onChanged: (_) => setState(() {}),
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          style: TextStyle(
                            color: widget.palette.text,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                          decoration: InputDecoration(
                            hintText: '0.00',
                            hintStyle:
                                TextStyle(color: widget.palette.textSecondary),
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'TIP PERCENTAGE (%)',
                  style: TextStyle(
                      color: widget.palette.textSecondary, fontSize: 12),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [0, 10, 15, 18, 20].map((p) {
                    final active = _tipController.text == '$p';
                    return ChoiceChip(
                      label: Text('$p%'),
                      selected: active,
                      selectedColor: widget.palette.primary,
                      backgroundColor: widget.palette.card,
                      labelStyle: TextStyle(
                        color: active
                            ? Colors.black
                            : widget.palette.textSecondary,
                        fontWeight: FontWeight.bold,
                      ),
                      onSelected: (_) => setState(() {
                        _tipController.text = '$p';
                      }),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                Text(
                  'NUMBER OF PEOPLE',
                  style: TextStyle(
                      color: widget.palette.textSecondary, fontSize: 12),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: widget.palette.card,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        onPressed: () {
                          if (_people > 1) {
                            setState(() {
                              _people--;
                              _syncDebtorsCount();
                            });
                          }
                        },
                        icon: Icon(LucideIcons.minus,
                            color: widget.palette.text),
                      ),
                      Row(
                        children: [
                          Icon(LucideIcons.users,
                              size: 20, color: widget.palette.text),
                          const SizedBox(width: 8),
                          Text(
                            '$_people',
                            style: TextStyle(
                              color: widget.palette.text,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      IconButton(
                        onPressed: () {
                          setState(() {
                            _people++;
                            _syncDebtorsCount();
                          });
                        },
                        icon:
                            Icon(LucideIcons.plus, color: widget.palette.text),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: widget.palette.card,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: widget.palette.border),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Total Bill',
                            style:
                                TextStyle(color: widget.palette.textSecondary),
                          ),
                          Text(
                            formatCurrency(total, widget.currency),
                            style: TextStyle(
                              color: widget.palette.textSecondary,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                      Divider(color: widget.palette.border, height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Per Person',
                            style: TextStyle(
                              color: widget.palette.text,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            formatCurrency(perPerson, widget.currency),
                            style: TextStyle(
                              color: widget.palette.primary,
                              fontSize: 26,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: widget.palette.card,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: widget.palette.border),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Add to Debt Tracker',
                                  style: TextStyle(
                                    color: widget.palette.text,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                Text(
                                  'Automatically create "Owes Me" records',
                                  style: TextStyle(
                                    color: widget.palette.textSecondary,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Switch(
                            value: _addToDebt,
                            onChanged: (v) => setState(() => _addToDebt = v),
                            activeThumbColor: Colors.black,
                            activeTrackColor: widget.palette.primary,
                          ),
                        ],
                      ),
                      if (_addToDebt && _people > 1)
                        for (int i = 0; i < _debtorControllers.length; i++)
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: TextField(
                              controller: _debtorControllers[i],
                              style: TextStyle(color: widget.palette.text),
                              decoration: InputDecoration(
                                prefixIcon: Icon(LucideIcons.user,
                                    color: widget.palette.textSecondary),
                                hintText:
                                    'Who owes you this? (Person ${i + 1})',
                                hintStyle: TextStyle(
                                    color: widget.palette.textSecondary),
                                filled: true,
                                fillColor: widget.palette.background,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                            ),
                          ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: perPerson > 0
                      ? () async {
                          final debtors = _addToDebt
                              ? _debtorControllers
                                  .map((c) => c.text.trim())
                                  .where((n) => n.isNotEmpty)
                                  .toList()
                              : <String>[];
                          final msg = await widget.onSaveShare(
                            amount: double.parse(perPerson.toStringAsFixed(2)),
                            note: 'Split Bill (Total: ${total.toStringAsFixed(2)})',
                            createDebt: _addToDebt,
                            debtors: debtors,
                          );
                          if (!context.mounted) return;
                          Navigator.of(context).pop();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(msg)),
                          );
                        }
                      : null,
                  icon: const Icon(LucideIcons.check, color: Colors.black),
                  label: const Text(
                    'Save My Share',
                    style: TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: widget.palette.primary,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
