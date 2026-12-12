import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../constants/app_constants.dart';
import '../models/types.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

Future<void> showAddTransactionModal({
  required BuildContext context,
  required List<Category> categories,
  required List<Wallet> wallets,
  required AppSettings settings,
  Transaction? initialData,
  RecurringProfile? initialRecurringProfile,
  TransactionType defaultType = TransactionType.expense,
  bool defaultRecurring = false,
  required VoidCallback onOpenCategorySettings,
  required Future<void> Function({
    String? editingId,
    RecurringProfile? editingRecurring,
    required double amount,
    required TransactionType type,
    required String categoryId,
    required String date,
    required String note,
    String? receiptUri,
    String? walletId,
    String? transferWalletId,
    CurrencyCode? originalCurrency,
    double? originalAmount,
    double? exchangeRate,
    RecurrenceFrequency? frequency,
    List<int> reminderDays,
  }) onSave,
  required AppPalette palette,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _AddTransactionSheet(
      categories: categories,
      wallets: wallets,
      settings: settings,
      initialData: initialData,
      initialRecurringProfile: initialRecurringProfile,
      defaultType: defaultType,
      defaultRecurring: defaultRecurring,
      onOpenCategorySettings: onOpenCategorySettings,
      onSave: onSave,
      palette: palette,
    ),
  );
}

class _AddTransactionSheet extends StatefulWidget {
  final List<Category> categories;
  final List<Wallet> wallets;
  final AppSettings settings;
  final Transaction? initialData;
  final RecurringProfile? initialRecurringProfile;
  final TransactionType defaultType;
  final bool defaultRecurring;
  final VoidCallback onOpenCategorySettings;
  final Future<void> Function({
    String? editingId,
    RecurringProfile? editingRecurring,
    required double amount,
    required TransactionType type,
    required String categoryId,
    required String date,
    required String note,
    String? receiptUri,
    String? walletId,
    String? transferWalletId,
    CurrencyCode? originalCurrency,
    double? originalAmount,
    double? exchangeRate,
    RecurrenceFrequency? frequency,
    List<int> reminderDays,
  }) onSave;
  final AppPalette palette;

  const _AddTransactionSheet({
    required this.categories,
    required this.wallets,
    required this.settings,
    this.initialData,
    this.initialRecurringProfile,
    required this.defaultType,
    required this.defaultRecurring,
    required this.onOpenCategorySettings,
    required this.onSave,
    required this.palette,
  });

  @override
  State<_AddTransactionSheet> createState() => _AddTransactionSheetState();
}

class _AddTransactionSheetState extends State<_AddTransactionSheet> {
  late TransactionType _type;
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;
  late final TextEditingController _foreignAmountController;
  late final TextEditingController _rateController;

  late String _categoryId;
  late String _date;
  String? _receiptUri;
  late bool _isRecurring;
  late RecurrenceFrequency _frequency;
  late List<int> _reminderDays;
  String? _walletId;
  String? _transferWalletId;

  bool _isForeignCurrency = false;
  late CurrencyCode _foreignCurrency;

  final _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    final rec = widget.initialRecurringProfile;
    final data = widget.initialData;

    _type = rec?.type ?? data?.type ?? widget.defaultType;
    final initAmt = rec?.amount ?? (data != null && data.amount > 0 ? data.amount : null);
    _amountController = TextEditingController(
      text: initAmt != null ? initAmt.toString() : '',
    );
    _noteController = TextEditingController(
      text: rec?.note ?? data?.note ?? '',
    );
    _categoryId = rec?.categoryId ?? data?.categoryId ?? '';
    _date = rec?.nextDueDate ??
        (data?.date.isNotEmpty == true
            ? data!.date
            : formatDateForInput(DateTime.now()));
    _receiptUri = data?.receiptUri;
    _isRecurring = rec != null ||
        data?.recurringId != null ||
        widget.defaultRecurring;
    _frequency = rec?.frequency ?? RecurrenceFrequency.monthly;
    _reminderDays = List<int>.from(rec?.reminderDays ?? const []);
    _walletId = data?.walletId;
    _transferWalletId = data?.transferWalletId;

    _isForeignCurrency = data?.originalCurrency != null;
    _foreignCurrency = data?.originalCurrency ??
        (widget.settings.currency == CurrencyCode.USD
            ? CurrencyCode.EUR
            : CurrencyCode.USD);
    _foreignAmountController = TextEditingController(
      text: data?.originalAmount?.toString() ?? '',
    );
    _rateController = TextEditingController(
      text: data?.exchangeRate?.toString() ?? '',
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    _foreignAmountController.dispose();
    _rateController.dispose();
    super.dispose();
  }

  Future<void> _fetchExchangeRate() async {
    if (_foreignCurrency == widget.settings.currency) return;
    try {
      final uri = Uri.parse(
          'https://api.exchangerate-api.com/v4/latest/${_foreignCurrency.name}');
      final res = await http.get(uri).timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final json = jsonDecode(res.body) as Map<String, dynamic>;
        final rates = json['rates'] as Map<String, dynamic>?;
        final rate = rates?[widget.settings.currency.name];
        if (rate is num && mounted) {
          setState(() {
            _rateController.text = rate.toString();
            _recomputeForeign();
          });
        }
      }
    } catch (_) {}
  }

  void _recomputeForeign() {
    if (!_isForeignCurrency) return;
    final fAmt = double.tryParse(_foreignAmountController.text) ?? 0;
    final rate = double.tryParse(_rateController.text) ?? 0;
    if (fAmt > 0 && rate > 0) {
      _amountController.text = (fAmt * rate).toStringAsFixed(2);
    }
  }

  Future<void> _pickReceipt(ImageSource source) async {
    try {
      final file = await _picker.pickImage(source: source, imageQuality: 75);
      if (file != null && mounted) {
        setState(() => _receiptUri = file.path);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not pick image: $e')),
      );
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: parseLocalDate(_date),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      setState(() => _date = formatDateForInput(picked));
    }
  }

  Future<void> _submit() async {
    final amt = double.tryParse(_amountController.text.trim()) ?? 0;
    if (amt <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid amount')),
      );
      return;
    }

    var catId = _categoryId;
    if (_type == TransactionType.transfer) {
      catId = 'transfer';
    } else if (catId.isEmpty) {
      catId = widget.categories
              .where((c) => c.type == _type && c.enabled)
              .firstOrNull
              ?.id ??
          'other';
    }

    await widget.onSave(
      editingId: widget.initialData?.id == 'new' ? null : widget.initialData?.id,
      editingRecurring: widget.initialRecurringProfile,
      amount: amt,
      type: _type,
      categoryId: catId,
      date: _date,
      note: _noteController.text.trim(),
      receiptUri: _receiptUri,
      walletId: _walletId,
      transferWalletId:
          _type == TransactionType.transfer ? _transferWalletId : null,
      originalCurrency: _isForeignCurrency ? _foreignCurrency : null,
      originalAmount: _isForeignCurrency
          ? double.tryParse(_foreignAmountController.text)
          : null,
      exchangeRate:
          _isForeignCurrency ? double.tryParse(_rateController.text) : null,
      frequency: _isRecurring ? _frequency : null,
      reminderDays: _isRecurring ? _reminderDays : const [],
    );

    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final filteredCats = widget.categories
        .where((c) => c.type == _type && c.enabled)
        .toList();
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      height: MediaQuery.of(context).size.height * 0.92,
      padding: EdgeInsets.only(bottom: bottomInset),
      decoration: BoxDecoration(
        color: widget.palette.background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
                  widget.initialData != null && widget.initialData!.id != 'new'
                      ? 'Edit Transaction'
                      : 'Add Transaction',
                  style: TextStyle(
                    color: widget.palette.text,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                TextButton(
                  onPressed: _submit,
                  child: Text(
                    'Save',
                    style: TextStyle(
                      color: widget.palette.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Type Tabs
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: widget.palette.card,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  for (final t in [
                    TransactionType.expense,
                    TransactionType.income,
                    if (widget.settings.enableWallets) TransactionType.transfer,
                  ])
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() {
                          _type = t;
                          _categoryId = '';
                        }),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: _type == t
                                ? widget.palette.primary
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            t.name[0].toUpperCase() + t.name.substring(1),
                            style: TextStyle(
                              color: _type == t
                                  ? Colors.black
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
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Amount Box
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: widget.palette.card,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: widget.palette.border),
                  ),
                  child: Row(
                    children: [
                      Text(
                        currencySymbol(widget.settings.currency),
                        style: TextStyle(
                          color: widget.palette.primary,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _amountController,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          style: TextStyle(
                            color: widget.palette.text,
                            fontSize: 28,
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
                      IconButton(
                        onPressed: () {
                          setState(() => _isForeignCurrency = !_isForeignCurrency);
                          if (_isForeignCurrency) _fetchExchangeRate();
                        },
                        icon: Icon(
                          LucideIcons.globe,
                          color: _isForeignCurrency
                              ? widget.palette.primary
                              : widget.palette.textSecondary,
                        ),
                      ),
                      IconButton(
                        onPressed: () => _pickReceipt(ImageSource.camera),
                        icon: Icon(LucideIcons.camera,
                            color: widget.palette.textSecondary),
                      ),
                      IconButton(
                        onPressed: () => _pickReceipt(ImageSource.gallery),
                        icon: Icon(LucideIcons.paperclip,
                            color: _receiptUri != null
                                ? widget.palette.primary
                                : widget.palette.textSecondary),
                      ),
                    ],
                  ),
                ),

                if (_isForeignCurrency) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: widget.palette.card,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: widget.palette.border),
                    ),
                    child: Row(
                      children: [
                        DropdownButton<CurrencyCode>(
                          value: _foreignCurrency,
                          dropdownColor: widget.palette.card,
                          style: TextStyle(color: widget.palette.text),
                          underline: const SizedBox.shrink(),
                          items: CurrencyCode.values
                              .map((c) => DropdownMenuItem(
                                    value: c,
                                    child: Text(c.name),
                                  ))
                              .toList(),
                          onChanged: (c) {
                            if (c != null) {
                              setState(() => _foreignCurrency = c);
                              _fetchExchangeRate();
                            }
                          },
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _foreignAmountController,
                            onChanged: (_) => setState(_recomputeForeign),
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            style: TextStyle(color: widget.palette.text),
                            decoration: const InputDecoration(
                              hintText: 'Foreign Amt',
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 80,
                          child: TextField(
                            controller: _rateController,
                            onChanged: (_) => setState(_recomputeForeign),
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            style: TextStyle(color: widget.palette.text),
                            decoration: const InputDecoration(
                              hintText: 'Rate',
                              isDense: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                if (_receiptUri != null && File(_receiptUri!).existsSync()) ...[
                  const SizedBox(height: 12),
                  Stack(
                    alignment: Alignment.topRight,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.file(
                          File(_receiptUri!),
                          height: 120,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      ),
                      IconButton(
                        onPressed: () => setState(() => _receiptUri = null),
                        icon: const Icon(LucideIcons.xCircle,
                            color: Colors.redAccent),
                      ),
                    ],
                  ),
                ],

                // Wallet selector
                if (widget.settings.enableWallets &&
                    widget.wallets.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(
                    _type == TransactionType.transfer
                        ? 'FROM ACCOUNT'
                        : 'ACCOUNT / WALLET',
                    style: TextStyle(
                      color: widget.palette.textSecondary,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: widget.wallets.map((w) {
                      final selected = _walletId == w.id;
                      return ChoiceChip(
                        label: Text(w.name),
                        selected: selected,
                        selectedColor: widget.palette.primary,
                        labelStyle: TextStyle(
                          color: selected ? Colors.black : widget.palette.text,
                        ),
                        onSelected: (_) => setState(() => _walletId = w.id),
                      );
                    }).toList(),
                  ),
                  if (_type == TransactionType.transfer) ...[
                    const SizedBox(height: 12),
                    Text(
                      'TO ACCOUNT',
                      style: TextStyle(
                        color: widget.palette.textSecondary,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: widget.wallets.map((w) {
                        final selected = _transferWalletId == w.id;
                        return ChoiceChip(
                          label: Text(w.name),
                          selected: selected,
                          selectedColor: widget.palette.success,
                          labelStyle: TextStyle(
                            color:
                                selected ? Colors.black : widget.palette.text,
                          ),
                          onSelected: (_) =>
                              setState(() => _transferWalletId = w.id),
                        );
                      }).toList(),
                    ),
                  ],
                ],

                // Category Grid
                if (_type != TransactionType.transfer) ...[
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'CATEGORY',
                        style: TextStyle(
                          color: widget.palette.textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.of(context).pop();
                          widget.onOpenCategorySettings();
                        },
                        child: Text(
                          'Manage',
                          style: TextStyle(
                            color: widget.palette.primary,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: filteredCats.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 4,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 0.92,
                    ),
                    itemBuilder: (_, idx) {
                      final cat = filteredCats[idx];
                      final selected = _categoryId == cat.id;
                      final catColor = hexToColor(cat.color);
                      return GestureDetector(
                        onTap: () => setState(() => _categoryId = cat.id),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: selected
                                    ? catColor
                                    : widget.palette.card,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: selected
                                      ? catColor
                                      : widget.palette.border,
                                  width: selected ? 2 : 1,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Icon(
                                getIconData(cat.icon),
                                size: 20,
                                color: selected
                                    ? Colors.white
                                    : widget.palette.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              cat.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: selected
                                    ? widget.palette.text
                                    : widget.palette.textSecondary,
                                fontSize: 11,
                                fontWeight: selected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],

                const SizedBox(height: 16),
                // Date & Note
                Row(
                  children: [
                    GestureDetector(
                      onTap: _pickDate,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 14),
                        decoration: BoxDecoration(
                          color: widget.palette.card,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: widget.palette.border),
                        ),
                        child: Row(
                          children: [
                            Icon(LucideIcons.calendar,
                                size: 16, color: widget.palette.primary),
                            const SizedBox(width: 6),
                            Text(
                              _date,
                              style: TextStyle(
                                color: widget.palette.text,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _noteController,
                        style: TextStyle(color: widget.palette.text),
                        decoration: InputDecoration(
                          hintText: 'Note or #tag...',
                          hintStyle:
                              TextStyle(color: widget.palette.textSecondary),
                          filled: true,
                          fillColor: widget.palette.card,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),
                // Recurring Toggle
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: widget.palette.card,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: widget.palette.border),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Icon(LucideIcons.repeat,
                                  size: 18, color: widget.palette.primary),
                              const SizedBox(width: 8),
                              Text(
                                'Recurring Transaction',
                                style: TextStyle(
                                  color: widget.palette.text,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          Switch(
                            value: _isRecurring,
                            onChanged: (v) => setState(() => _isRecurring = v),
                            activeThumbColor: Colors.white,
                            activeTrackColor: widget.palette.primary,
                          ),
                        ],
                      ),
                      if (_isRecurring) ...[
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          children: RecurrenceFrequency.values.map((f) {
                            final selected = _frequency == f;
                            return ChoiceChip(
                              label: Text(f.name),
                              selected: selected,
                              selectedColor: widget.palette.primary,
                              labelStyle: TextStyle(
                                color: selected
                                    ? Colors.black
                                    : widget.palette.text,
                              ),
                              onSelected: (_) => setState(() => _frequency = f),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          children: [1, 3, 7].map((days) {
                            final active = _reminderDays.contains(days);
                            return FilterChip(
                              label: Text('${days}d reminder'),
                              selected: active,
                              selectedColor: widget.palette.primary,
                              labelStyle: TextStyle(
                                color:
                                    active ? Colors.black : widget.palette.text,
                              ),
                              onSelected: (sel) => setState(() {
                                if (sel) {
                                  _reminderDays.add(days);
                                } else {
                                  _reminderDays.remove(days);
                                }
                              }),
                            );
                          }).toList(),
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: widget.palette.primary,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    'Save Transaction',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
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
