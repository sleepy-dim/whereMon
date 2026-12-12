import { Activity, AlertTriangle, TrendingDown, TrendingUp, Trophy } from 'lucide-react-native';
import React, { useMemo } from 'react';
import { StyleSheet, Text, View } from 'react-native';
import { Colors, useTheme } from '../theme';
import { Category, Debt, Transaction } from '../types';

interface HealthScoreWidgetProps {
    transactions: Transaction[];
    categories: Category[];
    debts: Debt[];
    balance: number;
}

export const HealthScoreWidget = ({ transactions, categories, debts, balance }: HealthScoreWidgetProps) => {
    const theme = useTheme();
    const colors = Colors[theme];

    const { score, grade, color, feedback, icon: StatusIcon } = useMemo(() => {
        const now = new Date();
        const thisMonthTx = transactions.filter(t => {
            const d = new Date(t.date);
            return d.getMonth() === now.getMonth() && d.getFullYear() === now.getFullYear();
        });

        const income = thisMonthTx.filter(t => t.type === 'income').reduce((s, t) => s + t.amount, 0);
        const expense = thisMonthTx.filter(t => t.type === 'expense').reduce((s, t) => s + t.amount, 0);

        // 1. Savings Ratio (Max 40 points)
        // Score is 40 if savings >= 20%
        let savingsScore = 0;
        if (income > 0) {
            const ratio = (income - expense) / income;
            savingsScore = Math.max(0, Math.min(40, (ratio / 0.20) * 40));
        }

        // 2. Budget Discipline (Max 30 points)
        // Based on % of budget used across all categories
        let budgetScore = 30;
        const totalBudget = categories.reduce((s, c) => s + (c.budget || 0), 0);
        if (totalBudget > 0) {
            const utilization = expense / totalBudget;
            // 30 points if utilization <= 80%, drops to 0 if utilization >= 120%
            if (utilization <= 0.8) {
                budgetScore = 30;
            } else {
                budgetScore = Math.max(0, Math.min(30, 30 - (((utilization - 0.8) / 0.4) * 30)));
            }
        }

        // 3. Debt Management (Max 15 points)
        // 15 points if 0 outstanding 'i_owe' debts. Linear scale down to 0 if 3 or more active 'i_owe' debts, or significant amount.
        let debtScore = 15;
        const activeIOwe = debts.filter(d => d.type === 'i_owe' && !d.completed);
        if (activeIOwe.length > 0) {
            debtScore = Math.max(0, 15 - (activeIOwe.length * 5));
        }

        // 4. Emergency Fund (Max 15 points)
        // 15 points if total active balance > 30-day average expenses
        let emergencyScore = 0;
        const past30Days = new Date(now);
        past30Days.setDate(past30Days.getDate() - 30);
        
        const last30DaysExp = transactions
            .filter(t => t.type === 'expense' && new Date(t.date) >= past30Days)
            .reduce((s, t) => s + t.amount, 0);

        if (last30DaysExp > 0 && balance >= last30DaysExp) {
            emergencyScore = 15;
        } else if (last30DaysExp > 0) {
            emergencyScore = Math.max(0, Math.min(15, (balance / last30DaysExp) * 15));
        } else if (balance > 0) {
            emergencyScore = 15; // If you have money but no expenses, that's good!
        }

        const totalScore = Math.round(savingsScore + budgetScore + debtScore + emergencyScore);

        let g = 'F';
        let c = colors.danger;
        let Ico = TrendingDown;
        let msg = "High spending relative to income and budget.";

        // Dynamic Feedback tailored to the weakest pillar
        const scores = [
            { name: "savings", ratio: savingsScore / 40 },
            { name: "budget", ratio: budgetScore / 30 },
            { name: "debt", ratio: debtScore / 15 },
            { name: "emergency", ratio: emergencyScore / 15 }
        ];
        
        const weakest = scores.reduce((min, current) => current.ratio < min.ratio ? current : min, scores[0]);

        if (totalScore === 0 && income === 0 && expense === 0 && balance === 0) {
            g = 'N/A'; c = colors.textSecondary; msg = "Start tracking to see your score."; Ico = Activity;
        } else if (totalScore >= 90) {
            g = 'A'; c = colors.success; msg = "Excellent management of income, budget, and assets!"; Ico = Trophy;
        } else if (totalScore >= 75) {
            g = 'B'; c = '#4ecdc4'; 
            msg = "Good balance! To reach A tier: " + (
                weakest.name === 'savings' ? "Try to save 20% of your income." : 
                weakest.name === 'budget' ? "Keep spending well under budget limits." : 
                weakest.name === 'debt' ? "Pay down your active debts." : 
                "Build up your accessible balance."
            );
            Ico = TrendingUp;
        } else if (totalScore >= 50) {
            g = 'C'; c = '#ffd700'; 
            msg = (
                weakest.name === 'savings' ? "Your spending is eating up most of your income." : 
                weakest.name === 'budget' ? "You are nearing or exceeding your category budgets." : 
                weakest.name === 'debt' ? "Your active debts are impacting your score." : 
                "Your available balance is lower than your monthly expenses."
            );
            Ico = AlertTriangle;
        } else {
            msg = (
                weakest.name === 'savings' ? "Your spending exceeds your income." : 
                weakest.name === 'budget' ? "You have severely exceeded your budgets." : 
                weakest.name === 'debt' ? "High number of active debts impacting health." : 
                "Low available balance relative to your spending."
            );
        }

        return { score: totalScore, grade: g, color: c, feedback: msg, icon: Ico };
    }, [transactions, categories, debts, balance, colors]);

    if (score === 0 && grade === 'N/A') return null;

    return (
        <View style={[styles.container, { backgroundColor: colors.card, borderColor: colors.border }]}>
            <View style={styles.header}>
                <View style={styles.titleRow}>
                    <Activity size={16} color={colors.textSecondary} />
                    <Text style={[styles.title, { color: colors.textSecondary }]}>Financial Health</Text>
                </View>
                <View style={[styles.gradeBadge, { backgroundColor: color + '20' }]}>
                    <Text style={[styles.gradeText, { color }]}>Grade {grade}</Text>
                </View>
            </View>

            <View style={styles.body}>
                <View style={styles.scoreContainer}>
                    <Text style={[styles.score, { color: colors.text }]}>{score}</Text>
                    <Text style={[styles.scoreMax, { color: colors.textSecondary }]}>/100</Text>
                </View>
                <View style={[styles.feedbackContainer, { borderLeftColor: colors.border }]}>
                    <StatusIcon size={18} color={color} style={{ marginRight: 6, marginTop: 2 }} />
                    <Text style={[styles.feedback, { color: colors.text }]} numberOfLines={2}>
                        {feedback}
                    </Text>
                </View>
            </View>
        </View>
    );
};

const styles = StyleSheet.create({
    container: {
        borderRadius: 16,
        padding: 16,
        borderWidth: 1,
        marginBottom: 16,
    },
    header: {
        flexDirection: 'row',
        justifyContent: 'space-between',
        alignItems: 'center',
        marginBottom: 12,
    },
    titleRow: {
        flexDirection: 'row',
        alignItems: 'center',
        gap: 6
    },
    title: {
        fontSize: 12,
        fontWeight: 'bold',
        textTransform: 'uppercase',
        letterSpacing: 1
    },
    gradeBadge: {
        paddingHorizontal: 8,
        paddingVertical: 4,
        borderRadius: 8,
    },
    gradeText: {
        fontWeight: '900',
        fontSize: 12,
    },
    body: {
        flexDirection: 'row',
        alignItems: 'center',
        justifyContent: 'space-between'
    },
    scoreContainer: {
        flexDirection: 'row',
        alignItems: 'baseline'
    },
    score: {
        fontSize: 36,
        fontWeight: '900',
    },
    scoreMax: {
        fontSize: 14,
        fontWeight: 'bold',
        marginLeft: 2
    },
    feedbackContainer: {
        flex: 1,
        flexDirection: 'row',
        marginLeft: 16,
        paddingLeft: 16,
        borderLeftWidth: 1,
    },
    feedback: {
        fontSize: 13,
        flex: 1,
        lineHeight: 18
    }
});
