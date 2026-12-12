import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../constants/app_constants.dart';
import '../models/types.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

Future<void> showAssetModal({
  required BuildContext context,
  Asset? initialData,
  required void Function(String name, double amount, AssetType type, String? note)
      onSave,
  required AppPalette palette,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _AssetModalSheet(
      initialData: initialData,
      onSave: onSave,
      palette: palette,
    ),
  );
}

class _AssetModalSheet extends StatefulWidget {
  final Asset? initialData;
  final void Function(String name, double amount, AssetType type, String? note)
      onSave;
  final AppPalette palette;

  const _AssetModalSheet({
    this.initialData,
    required this.onSave,
    required this.palette,
  });

  @override
  State<_AssetModalSheet> createState() => _AssetModalSheetState();
}

class _AssetModalSheetState extends State<_AssetModalSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;
  late AssetType _type;

  static const _assetTypes = [
    (AssetType.cash, 'Cash', LucideIcons.banknote, Color(0xFF4ECDC4)),
    (AssetType.crypto, 'Crypto', LucideIcons.bitcoin, Color(0xFFF7931A)),
    (AssetType.gold, 'Gold', LucideIcons.coins, Color(0xFFFFD700)),
    (AssetType.stock, 'Stock', LucideIcons.trendingUp, Color(0xFFFF6B6B)),
    (AssetType.realEstate, 'Property', LucideIcons.building, Color(0xFFA0A0A0)),
    (AssetType.other, 'Other', LucideIcons.helpCircle, Color(0xFF6C5CE7)),
  ];

  @override
  void initState() {
    super.initState();
    _nameController =
        TextEditingController(text: widget.initialData?.name ?? '');
    _amountController = TextEditingController(
      text: widget.initialData != null
          ? widget.initialData!.amount.toString()
          : '',
    );
    _noteController =
        TextEditingController(text: widget.initialData?.note ?? '');
    _type = widget.initialData?.type ?? AssetType.other;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _save() {
    final name = _nameController.text.trim();
    final val = double.tryParse(_amountController.text.trim());
    if (name.isEmpty || val == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid name and amount')),
      );
      return;
    }
    widget.onSave(name, val, _type, _noteController.text.trim());
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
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
                  widget.initialData != null ? 'Edit Asset' : 'Add New Asset',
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
                  'VALUE AMOUNT',
                  style: TextStyle(
                    color: widget.palette.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: widget.palette.card,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: widget.palette.border),
                  ),
                  child: Row(
                    children: [
                      Icon(LucideIcons.dollarSign,
                          size: 20, color: widget.palette.primary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _amountController,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          style: TextStyle(
                            color: widget.palette.text,
                            fontSize: 18,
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
                const SizedBox(height: 20),
                Text(
                  'ASSET NAME',
                  style: TextStyle(
                    color: widget.palette.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _nameController,
                  style: TextStyle(color: widget.palette.text, fontSize: 16),
                  decoration: InputDecoration(
                    hintText: 'e.g. Bitcoin, Apartment, Emergency Fund',
                    hintStyle: TextStyle(color: widget.palette.textSecondary),
                    filled: true,
                    fillColor: widget.palette.card,
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: widget.palette.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: widget.palette.primary),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'ASSET TYPE',
                  style: TextStyle(
                    color: widget.palette.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.2,
                  children: _assetTypes.map((item) {
                    final selected = _type == item.$1;
                    return GestureDetector(
                      onTap: () => setState(() => _type = item.$1),
                      child: Container(
                        decoration: BoxDecoration(
                          color: selected ? item.$4 : widget.palette.card,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: selected ? item.$4 : widget.palette.border,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              item.$3,
                              size: 20,
                              color: selected ? Colors.white : item.$4,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              item.$2,
                              style: TextStyle(
                                color: selected
                                    ? Colors.white
                                    : widget.palette.textSecondary,
                                fontSize: 12,
                                fontWeight: selected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 20),
                Text(
                  'NOTE (OPTIONAL)',
                  style: TextStyle(
                    color: widget.palette.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _noteController,
                  maxLines: 3,
                  style: TextStyle(color: widget.palette.text, fontSize: 15),
                  decoration: InputDecoration(
                    hintText: 'Details...',
                    hintStyle: TextStyle(color: widget.palette.textSecondary),
                    filled: true,
                    fillColor: widget.palette.card,
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: widget.palette.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: widget.palette.primary),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: _save,
                  icon: const Icon(LucideIcons.save, color: Colors.black),
                  label: const Text(
                    'Save Asset',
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

Future<void> showWalletsModal({
  required BuildContext context,
  Wallet? initialData,
  required void Function(
    String name,
    String icon,
    String color,
    bool excludeFromTotal,
  ) onSave,
  required AppPalette palette,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _WalletsModalSheet(
      initialData: initialData,
      onSave: onSave,
      palette: palette,
    ),
  );
}

class _WalletsModalSheet extends StatefulWidget {
  final Wallet? initialData;
  final void Function(
    String name,
    String icon,
    String color,
    bool excludeFromTotal,
  ) onSave;
  final AppPalette palette;

  const _WalletsModalSheet({
    this.initialData,
    required this.onSave,
    required this.palette,
  });

  @override
  State<_WalletsModalSheet> createState() => _WalletsModalSheetState();
}

class _WalletsModalSheetState extends State<_WalletsModalSheet> {
  late final TextEditingController _nameController;
  late String _iconName;
  late String _colorHex;
  late bool _excludeFromTotal;

  static const _icons = [
    'Wallet',
    'CreditCard',
    'Banknote',
    'Landmark',
    'PiggyBank',
    'Coins',
    'Building',
  ];

  static const _colors = [
    '#4ecdc4',
    '#ff6b6b',
    '#f7931a',
    '#6c5ce7',
    '#a0a0a0',
    '#ffd700',
    '#00cec9',
    '#fd79a8',
  ];

  @override
  void initState() {
    super.initState();
    _nameController =
        TextEditingController(text: widget.initialData?.name ?? '');
    _iconName = widget.initialData?.icon ?? 'Wallet';
    _colorHex = widget.initialData?.color ?? '#4ecdc4';
    _excludeFromTotal = widget.initialData?.excludeFromTotal ?? false;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activeColor = hexToColor(_colorHex);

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
                  widget.initialData != null
                      ? 'Edit Account'
                      : 'Add New Account',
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
                  'ACCOUNT NAME',
                  style: TextStyle(
                    color: widget.palette.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _nameController,
                  style: TextStyle(color: widget.palette.text, fontSize: 16),
                  decoration: InputDecoration(
                    hintText: 'e.g. Chase Bank, Cash, Amex',
                    hintStyle: TextStyle(color: widget.palette.textSecondary),
                    filled: true,
                    fillColor: widget.palette.card,
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: widget.palette.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: widget.palette.primary),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'ICON',
                  style: TextStyle(
                    color: widget.palette.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: _icons.map((ic) {
                    final selected = _iconName == ic;
                    return GestureDetector(
                      onTap: () => setState(() => _iconName = ic),
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: selected ? activeColor : widget.palette.card,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color:
                                selected ? activeColor : widget.palette.border,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          getIconData(ic),
                          size: 22,
                          color: selected ? Colors.white : widget.palette.text,
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 24),
                Text(
                  'COLOR',
                  style: TextStyle(
                    color: widget.palette.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: _colors.map((c) {
                    final selected = _colorHex.toLowerCase() == c.toLowerCase();
                    return GestureDetector(
                      onTap: () => setState(() => _colorHex = c),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: hexToColor(c),
                          shape: BoxShape.circle,
                          border: selected
                              ? Border.all(color: Colors.white, width: 3)
                              : null,
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 24),
                GestureDetector(
                  onTap: () =>
                      setState(() => _excludeFromTotal = !_excludeFromTotal),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: widget.palette.card,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _excludeFromTotal
                            ? activeColor
                            : widget.palette.border,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Exclude from Total Balance',
                                style: TextStyle(
                                  color: widget.palette.text,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                "Checking this hides this account's money from your main dashboard total.",
                                style: TextStyle(
                                  color: widget.palette.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: _excludeFromTotal
                                ? activeColor
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: _excludeFromTotal
                                  ? activeColor
                                  : widget.palette.border,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: _excludeFromTotal
                              ? const Icon(LucideIcons.check,
                                  size: 16, color: Colors.white)
                              : null,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                ElevatedButton.icon(
                  onPressed: () {
                    final name = _nameController.text.trim();
                    if (name.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text('Please enter a valid wallet name')),
                      );
                      return;
                    }
                    widget.onSave(name, _iconName, _colorHex, _excludeFromTotal);
                    Navigator.of(context).pop();
                  },
                  icon: const Icon(LucideIcons.save, color: Colors.black),
                  label: const Text(
                    'Save Account',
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
