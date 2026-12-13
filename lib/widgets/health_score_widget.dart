import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../models/types.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

class HealthScoreWidget extends StatelessWidget {
  final List<Transaction> transactions;
  final List<Category> categories;
  final List<Debt> debts;
  final double balance;
  final AppPalette palette;

  const HealthScoreWidget({
    super.key,
    required this.transactions,
    required this.categories,
    required this.debts,
    required this.balance,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final thisMonthTx = transactions.where((t) {
      final d = parseLocalDate(t.date);
      return d.month == now.month && d.year == now.year;
    }).toList();

    final income = thisMonthTx
        .where((t) => t.type == TransactionType.income)
        .fold(0.0, (s, t) => s + t.amount);
    final expense = thisMonthTx
        .where((t) => t.type == TransactionType.expense)
        .fold(0.0, (s, t) => s + t.amount);

    double savingsScore = 0;
    if (income > 0) {
      final ratio = (income - expense) / income;
      savingsScore = ((ratio / 0.20) * 40).clamp(0.0, 40.0);
    }

    double budgetScore = 30;
    final totalBudget = categories.fold(0.0, (s, c) => s + (c.budget ?? 0));
    if (totalBudget > 0) {
      final utilization = expense / totalBudget;
      if (utilization <= 0.8) {
        budgetScore = 30;
      } else {
        budgetScore = (30 - (((utilization - 0.8) / 0.4) * 30)).clamp(0.0, 30.0);
      }
    }

    double debtScore = 15;
    final activeIOwe =
        debts.where((d) => d.type == 'i_owe' && !d.completed).length;
    if (activeIOwe > 0) {
      debtScore = (15 - (activeIOwe * 5)).clamp(0, 15).toDouble();
    }

    double emergencyScore = 0;
    final past30Days = now.subtract(const Duration(days: 30));
    final last30DaysExp = transactions
        .where((t) =>
            t.type == TransactionType.expense &&
            !parseLocalDate(t.date).isBefore(past30Days))
        .fold(0.0, (s, t) => s + t.amount);

    if (last30DaysExp > 0 && balance >= last30DaysExp) {
      emergencyScore = 15;
    } else if (last30DaysExp > 0) {
      emergencyScore = ((balance / last30DaysExp) * 15).clamp(0.0, 15.0);
    } else if (balance > 0) {
      emergencyScore = 15;
    }

    final hasFinancialData =
        income > 0 ||
        expense > 0 ||
        totalBudget > 0 ||
        activeIOwe > 0 ||
        balance != 0 ||
        last30DaysExp > 0;
    if (!hasFinancialData) {
      return Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: palette.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: palette.border),
        ),
        child: Text(
          'Add transactions, a budget, or a debt to see your financial health score.',
          style: TextStyle(color: palette.textSecondary, fontSize: 13),
        ),
      );
    }

    final score =
        (savingsScore + budgetScore + debtScore + emergencyScore).round();

    final pillars = [
      (name: 'savings', ratio: savingsScore / 40),
      (name: 'budget', ratio: budgetScore / 30),
      (name: 'debt', ratio: debtScore / 15),
      (name: 'emergency', ratio: emergencyScore / 15),
    ];
    final weakest =
        pillars.reduce((a, b) => a.ratio < b.ratio ? a : b).name;

    String grade = 'F';
    Color color = palette.danger;
    IconData statusIcon = LucideIcons.trendingDown;
    String feedback;

    if (score >= 90) {
      grade = 'A';
      color = palette.success;
      statusIcon = LucideIcons.trophy;
      feedback = 'Excellent management of income, budget, and assets!';
    } else if (score >= 75) {
      grade = 'B';
      color = const Color(0xFF4ECDC4);
      statusIcon = LucideIcons.trendingUp;
      feedback = 'Good balance! To reach A tier: ${switch (weakest) {
        'savings' => 'Try to save 20% of your income.',
        'budget' => 'Keep spending well under budget limits.',
        'debt' => 'Pay down your active debts.',
        _ => 'Build up your accessible balance.',
      }}';
    } else if (score >= 50) {
      grade = 'C';
      color = const Color(0xFFFFD700);
      statusIcon = LucideIcons.alertTriangle;
      feedback = switch (weakest) {
        'savings' => 'Your spending is eating up most of your income.',
        'budget' => 'You are nearing or exceeding your category budgets.',
        'debt' => 'Your active debts are impacting your score.',
        _ => 'Your available balance is lower than your monthly expenses.',
      };
    } else {
      feedback = switch (weakest) {
        'savings' => 'Your spending exceeds your income.',
        'budget' => 'You have severely exceeded your budgets.',
        'debt' => 'High number of active debts impacting health.',
        _ => 'Low available balance relative to your spending.',
      };
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(LucideIcons.activity,
                      size: 16, color: palette.textSecondary),
                  const SizedBox(width: 6),
                  Text(
                    'FINANCIAL HEALTH',
                    style: TextStyle(
                      color: palette.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Grade $grade',
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    '$score',
                    style: TextStyle(
                      color: palette.text,
                      fontSize: 34,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    '/100',
                    style: TextStyle(
                      color: palette.textSecondary,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.only(left: 16),
                  decoration: BoxDecoration(
                    border: Border(left: BorderSide(color: palette.border)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(statusIcon, size: 18, color: color),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          feedback,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: palette.text,
                            fontSize: 13,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
