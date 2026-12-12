import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../constants/app_constants.dart';
import '../models/types.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

Future<void> showCategorySettingsModal({
  required BuildContext context,
  required List<Category> categories,
  required ValueChanged<String> onDeleteCategory,
  required ValueChanged<Category> onEditCategory,
  required void Function(String id, bool moveUp) onReorderCategory,
  required VoidCallback onAddPress,
  required AppPalette palette,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _CategorySettingsSheet(
      categories: categories,
      onDeleteCategory: onDeleteCategory,
      onEditCategory: onEditCategory,
      onReorderCategory: onReorderCategory,
      onAddPress: onAddPress,
      palette: palette,
    ),
  );
}

class _CategorySettingsSheet extends StatefulWidget {
  final List<Category> categories;
  final ValueChanged<String> onDeleteCategory;
  final ValueChanged<Category> onEditCategory;
  final void Function(String id, bool moveUp) onReorderCategory;
  final VoidCallback onAddPress;
  final AppPalette palette;

  const _CategorySettingsSheet({
    required this.categories,
    required this.onDeleteCategory,
    required this.onEditCategory,
    required this.onReorderCategory,
    required this.onAddPress,
    required this.palette,
  });

  @override
  State<_CategorySettingsSheet> createState() => _CategorySettingsSheetState();
}

class _CategorySettingsSheetState extends State<_CategorySettingsSheet> {
  TransactionType _typeFilter = TransactionType.expense;

  @override
  Widget build(BuildContext context) {
    final filtered =
        widget.categories.where((c) => c.type == _typeFilter).toList();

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
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(LucideIcons.arrowLeft, color: widget.palette.text),
                ),
                Text(
                  'Category settings',
                  style: TextStyle(
                    color: widget.palette.text,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 48),
              ],
            ),
          ),
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: widget.palette.card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: widget.palette.border),
            ),
            child: Row(
              children: [
                for (final t in [TransactionType.expense, TransactionType.income])
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _typeFilter = t),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: _typeFilter == t
                              ? widget.palette.border
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          t == TransactionType.expense ? 'Expense' : 'Income',
                          style: TextStyle(
                            color: _typeFilter == t
                                ? widget.palette.text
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
          Expanded(
            child: ListView.builder(
              itemCount: filtered.length,
              itemBuilder: (_, idx) {
                final cat = filtered[idx];
                return Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    border: Border(
                        bottom: BorderSide(color: widget.palette.border)),
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () {
                          if (cat.id == 'other' || cat.id == 'salary') {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                    'This core category cannot be deleted.'),
                              ),
                            );
                            return;
                          }
                          widget.onDeleteCategory(cat.id);
                          Navigator.of(context).pop();
                        },
                        icon: Icon(
                          LucideIcons.minusCircle,
                          color: widget.palette.danger,
                        ),
                      ),
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: hexToColor(cat.color),
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Icon(getIconData(cat.icon),
                            size: 18, color: Colors.white),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          cat.name,
                          style: TextStyle(
                            color: widget.palette.text,
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          Navigator.of(context).pop();
                          widget.onEditCategory(cat);
                        },
                        icon: Icon(LucideIcons.pencil,
                            size: 18, color: widget.palette.textSecondary),
                      ),
                      IconButton(
                        onPressed: () {
                          widget.onReorderCategory(cat.id, true);
                          setState(() {});
                        },
                        icon: Icon(LucideIcons.chevronUp,
                            size: 18, color: widget.palette.textSecondary),
                      ),
                      IconButton(
                        onPressed: () {
                          widget.onReorderCategory(cat.id, false);
                          setState(() {});
                        },
                        icon: Icon(LucideIcons.chevronDown,
                            size: 18, color: widget.palette.textSecondary),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  widget.onAddPress();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: widget.palette.primary,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  '+ Add category',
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

Future<void> showAddCategoryModal({
  required BuildContext context,
  Category? initialCategory,
  required ValueChanged<Category> onSave,
  required AppPalette palette,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _AddCategorySheet(
      initialCategory: initialCategory,
      onSave: onSave,
      palette: palette,
    ),
  );
}

class _AddCategorySheet extends StatefulWidget {
  final Category? initialCategory;
  final ValueChanged<Category> onSave;
  final AppPalette palette;

  const _AddCategorySheet({
    this.initialCategory,
    required this.onSave,
    required this.palette,
  });

  @override
  State<_AddCategorySheet> createState() => _AddCategorySheetState();
}

class _AddCategorySheetState extends State<_AddCategorySheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _budgetController;
  late TransactionType _type;
  late String _selectedColor;
  late String _selectedIcon;

  @override
  void initState() {
    super.initState();
    _nameController =
        TextEditingController(text: widget.initialCategory?.name ?? '');
    _budgetController = TextEditingController(
      text: widget.initialCategory?.budget != null
          ? widget.initialCategory!.budget!.toStringAsFixed(0)
          : '',
    );
    _type = widget.initialCategory?.type ?? TransactionType.expense;
    _selectedColor = widget.initialCategory?.color ?? categoryColors.first;
    _selectedIcon = widget.initialCategory?.icon ?? 'MoreHorizontal';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _budgetController.dispose();
    super.dispose();
  }

  void _save() {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;
    final budgetVal = _type == TransactionType.expense
        ? double.tryParse(_budgetController.text.trim())
        : null;
    widget.onSave(
      Category(
        id: widget.initialCategory?.id ?? '',
        name: name,
        icon: _selectedIcon,
        type: _type,
        color: _selectedColor,
        enabled: true,
        budget: budgetVal,
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.9,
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
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(
                    'Cancel',
                    style: TextStyle(
                        color: widget.palette.textSecondary, fontSize: 16),
                  ),
                ),
                Text(
                  widget.initialCategory != null
                      ? 'Edit category'
                      : 'Add category',
                  style: TextStyle(
                    color: widget.palette.text,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  onPressed: _nameController.text.trim().isNotEmpty ? _save : null,
                  icon: Icon(
                    LucideIcons.check,
                    color: _nameController.text.trim().isNotEmpty
                        ? widget.palette.primary
                        : widget.palette.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Row(
                  children: [
                    for (final t in [
                      TransactionType.expense,
                      TransactionType.income
                    ])
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _type = t),
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: _type == t
                                  ? widget.palette.primary.withValues(alpha: 0.2)
                                  : widget.palette.card,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: _type == t
                                    ? widget.palette.primary
                                    : widget.palette.border,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              t == TransactionType.expense
                                  ? 'Expense'
                                  : 'Income',
                              style: TextStyle(
                                color: widget.palette.text,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: hexToColor(_selectedColor),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Icon(getIconData(_selectedIcon),
                          size: 24, color: Colors.white),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: TextField(
                        controller: _nameController,
                        onChanged: (_) => setState(() {}),
                        style:
                            TextStyle(color: widget.palette.text, fontSize: 16),
                        decoration: InputDecoration(
                          hintText: 'Category name',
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
                if (_type == TransactionType.expense) ...[
                  const SizedBox(height: 16),
                  TextField(
                    controller: _budgetController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    style: TextStyle(color: widget.palette.text),
                    decoration: InputDecoration(
                      labelText: 'Monthly Budget (Optional)',
                      filled: true,
                      fillColor: widget.palette.card,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                Text(
                  'COLOR',
                  style: TextStyle(
                    color: widget.palette.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: categoryColors.map((c) {
                    final selected =
                        _selectedColor.toLowerCase() == c.toLowerCase();
                    return GestureDetector(
                      onTap: () => setState(() => _selectedColor = c),
                      child: Container(
                        width: 34,
                        height: 34,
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
                for (final group in categoryIconsGroups) ...[
                  Text(
                    group.title.toUpperCase(),
                    style: TextStyle(
                      color: widget.palette.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: group.data.map((ic) {
                      final selected = _selectedIcon == ic;
                      return GestureDetector(
                        onTap: () => setState(() => _selectedIcon = ic),
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: selected
                                ? hexToColor(_selectedColor)
                                : widget.palette.card,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: selected
                                  ? hexToColor(_selectedColor)
                                  : widget.palette.border,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            getIconData(ic),
                            size: 20,
                            color: selected ? Colors.white : widget.palette.text,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
