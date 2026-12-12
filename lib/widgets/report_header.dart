import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../models/types.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

class _TimelineItem {
  final String top;
  final String bottom;
  final DateTime value;
  final bool active;

  const _TimelineItem({
    required this.top,
    required this.bottom,
    required this.value,
    required this.active,
  });
}

class ReportHeader extends StatefulWidget {
  final ReportPeriod reportPeriod;
  final ValueChanged<ReportPeriod> onPeriodChange;
  final DateTime viewDate;
  final ValueChanged<DateTime> onDateChange;
  final VoidCallback onExport;
  final TransactionType reportType;
  final ValueChanged<TransactionType> onTypeChange;
  final AppPalette palette;

  const ReportHeader({
    super.key,
    required this.reportPeriod,
    required this.onPeriodChange,
    required this.viewDate,
    required this.onDateChange,
    required this.onExport,
    required this.reportType,
    required this.onTypeChange,
    required this.palette,
  });

  @override
  State<ReportHeader> createState() => _ReportHeaderState();
}

class _ReportHeaderState extends State<ReportHeader> {
  final ScrollController _scrollController = ScrollController();

  List<_TimelineItem> _buildTimelineItems() {
    final items = <_TimelineItem>[];
    if (widget.reportPeriod == ReportPeriod.year) {
      final centerYear = widget.viewDate.year;
      for (int i = -2; i <= 2; i++) {
        final y = centerYear + i;
        items.add(_TimelineItem(
          top: '$y',
          bottom: '',
          value: DateTime(y, 1, 1),
          active: i == 0,
        ));
      }
    } else if (widget.reportPeriod == ReportPeriod.month) {
      final year = widget.viewDate.year;
      final month = widget.viewDate.month;
      for (int i = 1; i <= 12; i++) {
        final d = DateTime(year, i, 1);
        items.add(_TimelineItem(
          top: DateFormat.MMM().format(d),
          bottom: '',
          value: d,
          active: i == month,
        ));
      }
    } else {
      final year = widget.viewDate.year;
      final month = widget.viewDate.month;
      var d = getStartOfWeek(DateTime(year, month, 1));
      final activeStart = getStartOfWeek(widget.viewDate);

      for (int guard = 0; guard < 8; guard++) {
        final start = d;
        final end = getEndOfWeek(d);
        final mid = start.add(const Duration(days: 3));
        if (mid.year > year) break;
        if (mid.month > month && mid.day > 7) break;

        items.add(_TimelineItem(
          top: '${start.day}-${end.day}',
          bottom: DateFormat.MMM().format(start),
          value: start,
          active: start.year == activeStart.year &&
              start.month == activeStart.month &&
              start.day == activeStart.day,
        ));
        d = d.add(const Duration(days: 7));
      }
    }
    return items;
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final items = _buildTimelineItems();
    final isExpense = widget.reportType == TransactionType.expense;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      final activeIdx = items.indexWhere((i) => i.active);
      if (activeIdx >= 0) {
        final target = (activeIdx * 72.0) -
            (MediaQuery.of(context).size.width / 2) +
            36;
        _scrollController.animateTo(
          target.clamp(0.0, _scrollController.position.maxScrollExtent),
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });

    return Container(
      color: widget.palette.card,
      padding: const EdgeInsets.only(top: 14, bottom: 12),
      child: Column(
        children: [
          GestureDetector(
            onTap: () => widget.onTypeChange(
              isExpense ? TransactionType.income : TransactionType.expense,
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                color: (isExpense
                        ? const Color(0xFFFF6B6B)
                        : const Color(0xFF4ECDC4))
                    .withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    isExpense ? 'Expenses' : 'Income',
                    style: TextStyle(
                      color: isExpense
                          ? widget.palette.danger
                          : widget.palette.success,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    LucideIcons.chevronDown,
                    size: 14,
                    color: isExpense
                        ? widget.palette.danger
                        : widget.palette.success,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: widget.palette.isDark
                          ? Colors.black.withValues(alpha: 0.4)
                          : Colors.black.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        for (final p in ReportPeriod.values)
                          Expanded(
                            child: GestureDetector(
                              onTap: () => widget.onPeriodChange(p),
                              child: Container(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 6),
                                decoration: BoxDecoration(
                                  color: widget.reportPeriod == p
                                      ? Colors.white
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  p.name[0].toUpperCase() + p.name.substring(1),
                                  style: TextStyle(
                                    color: widget.reportPeriod == p
                                        ? Colors.black
                                        : widget.palette.textSecondary,
                                    fontSize: 12,
                                    fontWeight: widget.reportPeriod == p
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                GestureDetector(
                  onTap: widget.onExport,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: widget.palette.isDark
                          ? Colors.black.withValues(alpha: 0.4)
                          : Colors.black.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      LucideIcons.download,
                      size: 16,
                      color: widget.palette.text,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 46,
            child: ListView.separated(
              controller: _scrollController,
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, idx) {
                final item = items[idx];
                return GestureDetector(
                  onTap: () => widget.onDateChange(item.value),
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 56),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: item.active
                          ? const Color(0xFFFFD700)
                          : (widget.palette.isDark
                              ? Colors.white.withValues(alpha: 0.04)
                              : Colors.black.withValues(alpha: 0.04)),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          item.top,
                          style: TextStyle(
                            color: item.active
                                ? Colors.black
                                : widget.palette.textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (item.bottom.isNotEmpty)
                          Text(
                            item.bottom,
                            style: TextStyle(
                              color: item.active
                                  ? Colors.black87
                                  : widget.palette.textSecondary,
                              fontSize: 9,
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
