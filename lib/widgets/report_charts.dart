import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../constants/app_constants.dart';
import '../models/types.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

class _ChartBucket {
  final String id;
  final String name;
  final String icon;
  final Color color;
  final double value;
  final double percent;
  final int count;

  const _ChartBucket({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    required this.value,
    required this.percent,
    required this.count,
  });
}

class ReportCharts extends StatefulWidget {
  final List<Category> categories;
  final List<Transaction> filteredData;
  final List<Transaction> allTransactions;
  final ReportPeriod reportPeriod;
  final DateTime viewDate;
  final CurrencyCode currency;
  final TransactionType reportType;
  final AppPalette palette;

  const ReportCharts({
    super.key,
    required this.categories,
    required this.filteredData,
    required this.allTransactions,
    required this.reportPeriod,
    required this.viewDate,
    required this.currency,
    required this.reportType,
    required this.palette,
  });

  @override
  State<ReportCharts> createState() => _ReportChartsState();
}

class _ReportChartsState extends State<ReportCharts> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  List<_ChartBucket> _buildBuckets() {
    final matching = widget.filteredData
        .where((t) =>
            t.type == widget.reportType && t.categoryId != 'transfer')
        .toList();
    final totalAmount = matching.fold(0.0, (s, t) => s + t.amount);
    final grouped = <String,
        ({String name, String icon, Color color, double value, int count})>{};

    for (final t in matching) {
      final cat =
          widget.categories.where((c) => c.id == t.categoryId).firstOrNull;
      String id = t.categoryId;
      String name = cat?.name ?? 'Unknown';
      String icon = cat?.icon ?? 'MoreHorizontal';
      Color color = hexToColor(cat?.color ?? '#888888');
      final isOther =
          cat?.name == 'Other' || t.categoryId == 'other' || cat == null;

      if (isOther && t.note.isNotEmpty) {
        final clean = t.note.trim();
        name = clean;
        id = 'other_${clean.toLowerCase()}';
        color = stringToColor(
          clean.toLowerCase(),
          cat?.color ?? '#6b7280',
          widget.categories,
        );
      } else if (isOther) {
        name = 'Other/Unknown';
        id = 'other_misc';
      }

      final prev = grouped[id];
      grouped[id] = (
        name: name,
        icon: icon,
        color: color,
        value: (prev?.value ?? 0) + t.amount,
        count: (prev?.count ?? 0) + 1,
      );
    }

    final list = grouped.entries
        .map((e) => _ChartBucket(
              id: e.key,
              name: e.value.name,
              icon: e.value.icon,
              color: e.value.color,
              value: e.value.value,
              percent: totalAmount > 0 ? (e.value.value / totalAmount) * 100 : 0,
              count: e.value.count,
            ))
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return list;
  }

  double _dailyAvg(double total) {
    int days = 30;
    final now = DateTime.now();
    if (widget.reportPeriod == ReportPeriod.week) {
      days = 7;
    } else if (widget.reportPeriod == ReportPeriod.year) {
      if (now.year == widget.viewDate.year) {
        final start = DateTime(now.year, 1, 1);
        days = now.difference(start).inDays + 1;
      } else {
        days = 365;
      }
    } else {
      if (now.month == widget.viewDate.month &&
          now.year == widget.viewDate.year) {
        days = now.day;
      } else {
        days = DateTime(widget.viewDate.year, widget.viewDate.month + 1, 0).day;
      }
    }
    return total / (days < 1 ? 1 : days);
  }

  List<({String label, double income, double expense})> _monthlyTrend() {
    final data = <({String label, double income, double expense})>[];
    for (int i = 5; i >= 0; i--) {
      final d = DateTime(widget.viewDate.year, widget.viewDate.month - i, 1);
      final label = DateFormat.MMM().format(d);
      final inMonth = widget.allTransactions.where((t) {
        final td = parseLocalDate(t.date);
        return td.year == d.year && td.month == d.month;
      });
      final inc = inMonth
          .where((t) => t.type == TransactionType.income)
          .fold(0.0, (s, t) => s + t.amount);
      final exp = inMonth
          .where((t) => t.type == TransactionType.expense)
          .fold(0.0, (s, t) => s + t.amount);
      data.add((label: label, income: inc, expense: exp));
    }
    return data;
  }

  @override
  Widget build(BuildContext context) {
    final buckets = _buildBuckets();
    final total = buckets.fold(0.0, (s, b) => s + b.value);
    final incTotal = widget.filteredData
        .where((t) => t.type == TransactionType.income)
        .fold(0.0, (s, t) => s + t.amount);
    final expTotal = widget.filteredData
        .where((t) => t.type == TransactionType.expense)
        .fold(0.0, (s, t) => s + t.amount);
    final ratioSum = incTotal + expTotal;
    final trendData = _monthlyTrend();

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Ratio Bar
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'INCOME',
                style: TextStyle(
                  color: widget.palette.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                'EXPENSES',
                style: TextStyle(
                  color: widget.palette.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Container(
              height: 12,
              color: widget.palette.isDark
                  ? const Color(0xFF333333)
                  : const Color(0xFFE0E0E0),
              child: ratioSum == 0
                  ? const SizedBox.expand()
                  : Row(
                      children: [
                        if (incTotal > 0)
                          Expanded(
                            flex: ((incTotal / ratioSum) * 1000).round().clamp(1, 1000),
                            child: Container(color: const Color(0xFF4ECDC4)),
                          ),
                        if (expTotal > 0)
                          Expanded(
                            flex: ((expTotal / ratioSum) * 1000).round().clamp(1, 1000),
                            child: Container(color: const Color(0xFFFF6B6B)),
                          ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 20),

          // Stats Grid
          if (total > 0) ...[
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: widget.palette.card,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: widget.palette.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(LucideIcons.calendar,
                                size: 14, color: widget.palette.textSecondary),
                            const SizedBox(width: 6),
                            Text(
                              'DAILY AVG',
                              style: TextStyle(
                                color: widget.palette.textSecondary,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          formatCurrency(_dailyAvg(total), widget.currency),
                          style: TextStyle(
                            color: widget.palette.text,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: widget.palette.card,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: widget.palette.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              LucideIcons.arrowUpRight,
                              size: 14,
                              color: widget.reportType == TransactionType.expense
                                  ? const Color(0xFFFF6B6B)
                                  : const Color(0xFF4ECDC4),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              widget.reportType == TransactionType.expense
                                  ? 'TOP SPEND'
                                  : 'TOP SOURCE',
                              style: TextStyle(
                                color: widget.palette.textSecondary,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          buckets.isNotEmpty ? buckets.first.name : '-',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: widget.palette.text,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (buckets.isNotEmpty)
                          Text(
                            formatCurrency(buckets.first.value, widget.currency),
                            style: TextStyle(
                              color: widget.palette.textSecondary,
                              fontSize: 10,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
          ],

          // Swipeable Chart Pages
          SizedBox(
            height: 260,
            child: PageView(
              controller: _pageController,
              onPageChanged: (p) => setState(() => _currentPage = p),
              children: [
                _buildDonutPage(buckets, total),
                _buildCashFlowPage(buckets, total),
                _buildTrendPage(trendData),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(3, (i) {
              return Container(
                width: 6,
                height: 6,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _currentPage == i
                      ? const Color(0xFFFFD700)
                      : widget.palette.border,
                ),
              );
            }),
          ),

          const SizedBox(height: 24),
          Text(
            '${widget.reportType == TransactionType.expense ? 'Spending' : 'Income'} Breakdown',
            style: TextStyle(
              color: widget.palette.text,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          if (total <= 0)
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  'No data available for this period',
                  style: TextStyle(
                    color: widget.palette.textSecondary,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
            )
          else
            for (final item in buckets)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  border:
                      Border(bottom: BorderSide(color: widget.palette.border)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: item.color,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      alignment: Alignment.center,
                      child: Icon(getIconData(item.icon),
                          size: 16, color: Colors.white),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                item.name,
                                style: TextStyle(
                                  color: widget.palette.text,
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                formatCurrency(item.value, widget.currency),
                                style: TextStyle(
                                  color: widget.palette.text,
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${item.count} transactions',
                                style: TextStyle(
                                  color: widget.palette.textSecondary,
                                  fontSize: 11,
                                ),
                              ),
                              Text(
                                '${item.percent.toStringAsFixed(1)}%',
                                style: TextStyle(
                                  color: widget.palette.textSecondary,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: (item.percent / 100).clamp(0.0, 1.0),
                              minHeight: 7,
                              backgroundColor: widget.palette.isDark
                                  ? const Color(0xFF333333)
                                  : const Color(0xFFE0E0E0),
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(item.color),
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
    );
  }

  Widget _buildDonutPage(List<_ChartBucket> buckets, double total) {
    final sections = total == 0
        ? [
            PieChartSectionData(
              value: 1,
              color: widget.palette.isDark
                  ? const Color(0xFF333333)
                  : const Color(0xFFE0E0E0),
              radius: 16,
              showTitle: false,
            ),
          ]
        : buckets
            .map(
              (b) => PieChartSectionData(
                value: b.value,
                color: b.color,
                radius: 16,
                showTitle: false,
              ),
            )
            .toList();

    return Row(
      children: [
        SizedBox(
          width: 155,
          height: 155,
          child: Stack(
            alignment: Alignment.center,
            children: [
              PieChart(
                PieChartData(
                  sections: sections,
                  centerSpaceRadius: 54,
                  sectionsSpace: total == 0 ? 0 : 2,
                  startDegreeOffset: -90,
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    formatCurrency(total, widget.currency),
                    style: TextStyle(
                      color: widget.palette.text,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'TOTAL',
                    style: TextStyle(
                      color: widget.palette.textSecondary,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: buckets.take(4).map((b) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Container(
                      width: 11,
                      height: 11,
                      decoration: BoxDecoration(
                        color: b.color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        b.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: widget.palette.text,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Text(
                      '${b.percent.toStringAsFixed(1)}%',
                      style: TextStyle(
                        color: widget.palette.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildCashFlowPage(List<_ChartBucket> buckets, double total) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(LucideIcons.activity,
                size: 16, color: widget.palette.textSecondary),
            const SizedBox(width: 6),
            Text(
              'Cash Flow Analysis',
              style: TextStyle(
                color: widget.palette.textSecondary,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (total == 0)
          Expanded(
            child: Center(
              child: Text(
                'No cash flow data for this period.',
                style: TextStyle(color: widget.palette.textSecondary),
              ),
            ),
          )
        else
          Expanded(
            child: ListView(
              children: buckets.take(6).map((b) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 86,
                        child: Text(
                          widget.reportType == TransactionType.expense
                              ? 'Total Funds'
                              : b.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: widget.palette.textSecondary,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Stack(
                          alignment: Alignment.centerLeft,
                          children: [
                            Container(
                              height: 16,
                              decoration: BoxDecoration(
                                color: widget.palette.border
                                    .withValues(alpha: 0.3),
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            FractionallySizedBox(
                              widthFactor: (b.percent / 100).clamp(0.05, 1.0),
                              child: Container(
                                height: 16,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      b.color.withValues(alpha: 0.7),
                                      b.color,
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 88,
                        child: Text(
                          widget.reportType == TransactionType.expense
                              ? b.name
                              : formatCurrency(b.value, widget.currency),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            color: widget.palette.text,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
      ],
    );
  }

  Widget _buildTrendPage(
    List<({String label, double income, double expense})> data,
  ) {
    final maxY = data.fold<double>(
      100,
      (m, e) => [m, e.income, e.expense].reduce((a, b) => a > b ? a : b),
    );

    return Column(
      children: [
        Text(
          'Income & Expense Trend',
          style: TextStyle(
            color: widget.palette.textSecondary,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _legendDot(const Color(0xFF4ECDC4), 'Income'),
            const SizedBox(width: 16),
            _legendDot(const Color(0xFFFF6B6B), 'Expense'),
          ],
        ),
        const SizedBox(height: 12),
        Expanded(
          child: BarChart(
            BarChartData(
              maxY: maxY * 1.15,
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                getDrawingHorizontalLine: (_) => FlLine(
                  color: widget.palette.border.withValues(alpha: 0.5),
                  strokeWidth: 0.8,
                ),
              ),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false)),
                rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false)),
                leftTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false)),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (val, meta) {
                      final i = val.toInt();
                      if (i < 0 || i >= data.length) {
                        return const SizedBox.shrink();
                      }
                      return Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          data[i].label,
                          style: TextStyle(
                            color: widget.palette.textSecondary,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              barGroups: List.generate(data.length, (i) {
                return BarChartGroupData(
                  x: i,
                  barsSpace: 4,
                  barRods: [
                    BarChartRodData(
                      toY: data[i].income,
                      color: const Color(0xFF4ECDC4),
                      width: 10,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(4),
                      ),
                    ),
                    BarChartRodData(
                      toY: data[i].expense,
                      color: const Color(0xFFFF6B6B),
                      width: 10,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(4),
                      ),
                    ),
                  ],
                );
              }),
            ),
          ),
        ),
      ],
    );
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            color: widget.palette.textSecondary,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
