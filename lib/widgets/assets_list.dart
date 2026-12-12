import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../models/types.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

class AssetsList extends StatelessWidget {
  final List<Asset> assets;
  final AppSettings settings;
  final VoidCallback onAdd;
  final ValueChanged<Asset> onEdit;
  final ValueChanged<String> onDelete;
  final AppPalette palette;

  const AssetsList({
    super.key,
    required this.assets,
    required this.settings,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
    required this.palette,
  });

  IconData _assetIcon(AssetType type) {
    switch (type) {
      case AssetType.cash:
        return LucideIcons.banknote;
      case AssetType.crypto:
        return LucideIcons.bitcoin;
      case AssetType.gold:
        return LucideIcons.coins;
      case AssetType.stock:
        return LucideIcons.trendingUp;
      case AssetType.realEstate:
        return LucideIcons.building;
      case AssetType.other:
        return LucideIcons.helpCircle;
    }
  }

  Color _assetColor(AssetType type) {
    switch (type) {
      case AssetType.cash:
        return const Color(0xFF4ECDC4);
      case AssetType.crypto:
        return const Color(0xFFF7931A);
      case AssetType.gold:
        return const Color(0xFFFFD700);
      case AssetType.stock:
        return const Color(0xFFFF6B6B);
      case AssetType.realEstate:
        return const Color(0xFFA0A0A0);
      case AssetType.other:
        return const Color(0xFF6C5CE7);
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalAssets = assets.fold(0.0, (s, a) => s + a.amount);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          margin: const EdgeInsets.only(bottom: 24),
          decoration: BoxDecoration(
            color: palette.card,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: palette.primary),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'TOTAL ASSETS',
                    style: TextStyle(
                      color: palette.textSecondary,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    formatCurrency(totalAssets, settings.currency),
                    style: TextStyle(
                      color: palette.primary,
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              GestureDetector(
                onTap: onAdd,
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: palette.primary,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: const Icon(LucideIcons.plus, color: Colors.black),
                ),
              ),
            ],
          ),
        ),
        if (assets.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 40),
            child: Column(
              children: [
                Icon(
                  LucideIcons.coins,
                  size: 48,
                  color: palette.textSecondary.withValues(alpha: 0.5),
                ),
                const SizedBox(height: 12),
                Text(
                  'No assets tracked yet.',
                  style: TextStyle(
                    color: palette.textSecondary,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Add your savings, crypto, or investments.',
                  style: TextStyle(color: palette.textSecondary, fontSize: 14),
                ),
              ],
            ),
          )
        else
          for (final asset in assets)
            GestureDetector(
              onTap: () => onEdit(asset),
              onLongPress: () => onDelete(asset.id),
              child: Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: palette.card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: palette.border),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      margin: const EdgeInsets.only(right: 16),
                      decoration: BoxDecoration(
                        color: _assetColor(asset.type),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Icon(_assetIcon(asset.type),
                          size: 20, color: Colors.white),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            asset.name,
                            style: TextStyle(
                              color: palette.text,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            asset.type.wireValue.replaceAll('_', ' '),
                            style: TextStyle(
                              color: palette.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          formatCurrency(asset.amount, settings.currency),
                          style: TextStyle(
                            color: palette.text,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (asset.note != null && asset.note!.isNotEmpty)
                          Text(
                            asset.note!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: palette.textSecondary,
                              fontSize: 11,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        const SizedBox(height: 20),
        Center(
          child: Text(
            'Long press an item to delete.',
            style: TextStyle(
              color: palette.textSecondary,
              fontSize: 12,
              fontStyle: FontStyle.italic,
            ),
          ),
        ),
        const SizedBox(height: 80),
      ],
    );
  }
}
