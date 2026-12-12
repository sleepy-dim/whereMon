import { X } from 'lucide-react-native';
import React from 'react';
import { Modal, ScrollView, StyleSheet, Text, TouchableOpacity, View } from 'react-native';
import { Colors, useTheme } from '../theme';
import { Category, Transaction } from '../types';
import { formatCurrency } from '../utils';
import { TransactionItem } from './TransactionList';

interface DayDetailModalProps {
    visible: boolean;
    onClose: () => void;
    date: Date;
    transactions: Transaction[];
    categories: Category[];
    onView: (t: Transaction) => void;
    onEdit: (t: Transaction) => void;
    onDelete: (id: string) => void;
    currency: string;
}

export const DayDetailModal = ({
    visible,
    onClose,
    date,
    transactions,
    categories,
    onView,
    onEdit,
    onDelete,
    currency
}: DayDetailModalProps) => {
    const theme = useTheme();
    const colors = Colors[theme];

    const income = transactions.filter(t => t.type === 'income').reduce((sum, t) => sum + t.amount, 0);
    const expense = transactions.filter(t => t.type === 'expense').reduce((sum, t) => sum + t.amount, 0);
    const total = income - expense;

    return (
        <Modal
            visible={visible}
            animationType="slide"
            transparent={true}
            onRequestClose={onClose}
        >
            <View style={styles.overlay}>
                <View style={[styles.container, { backgroundColor: colors.background }]}>
                    {/* Header */}
                    <View style={styles.header}>
                        <View>
                            <Text style={[styles.dateNum, { color: colors.text }]}>{date.getDate()}</Text>
                            <Text style={[styles.dateMonth, { color: colors.textSecondary }]}>
                                {date.toLocaleDateString('default', { month: 'long', year: 'numeric' })}
                            </Text>
                            <Text style={[styles.dateDay, { color: colors.textSecondary }]}>
                                {date.toLocaleDateString('default', { weekday: 'long' })}
                            </Text>
                        </View>
                        <TouchableOpacity onPress={onClose} style={[styles.closeBtn, { backgroundColor: colors.border }]}>
                            <X size={24} color={colors.textSecondary} />
                        </TouchableOpacity>
                    </View>

                    {/* Summary Card */}
                    <View style={[styles.summaryCard, { backgroundColor: colors.card }]}>
                        <View style={styles.summaryRow}>
                            <View>
                                <Text style={[styles.summaryLabel, { color: colors.textSecondary }]}>Income</Text>
                                <Text style={[styles.summaryValue, { color: colors.success }]}>
                                    +{formatCurrency(income, currency as any)}
                                </Text>
                            </View>
                            <View style={{ alignItems: 'flex-end' }}>
                                <Text style={[styles.summaryLabel, { color: colors.textSecondary }]}>Expense</Text>
                                <Text style={[styles.summaryValue, { color: colors.danger }]}>
                                    -{formatCurrency(expense, currency as any)}
                                </Text>
                            </View>
                        </View>
                        <View style={{ height: 1, backgroundColor: colors.border, marginVertical: 12 }} />
                        <View style={{ flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center' }}>
                            <Text style={[styles.summaryLabel, { color: colors.textSecondary }]}>Net Total</Text>
                            <Text style={[styles.summaryTotal, { color: total >= 0 ? colors.text : colors.danger }]}>
                                {total > 0 ? '+' : ''}{formatCurrency(total, currency as any)}
                            </Text>
                        </View>
                    </View>

                    {/* Transactions List */}
                    <Text style={[styles.listTitle, { color: colors.text }]}>Transactions</Text>
                    <ScrollView contentContainerStyle={{ paddingBottom: 40 }} showsVerticalScrollIndicator={false}>
                        {transactions.length === 0 ? (
                            <Text style={[styles.emptyText, { color: colors.textSecondary }]}>No transactions for this day.</Text>
                        ) : (
                            transactions.map(t => (
                                <View key={t.id} style={[styles.itemWrapper, { backgroundColor: colors.background }]}>
                                    <TransactionItem
                                        t={t}
                                        category={categories.find(c => c.id === t.categoryId)}
                                        onView={(transaction) => {
                                            onClose(); // Close this modal first
                                            onView(transaction);
                                        }}
                                        onEdit={(transaction) => {
                                            onClose(); // Close this modal first
                                            onEdit(transaction);
                                        }}
                                        onDelete={onDelete}
                                    />
                                </View>
                            ))
                        )}
                    </ScrollView>
                </View>
            </View>
        </Modal>
    );
};

const styles = StyleSheet.create({
    overlay: { flex: 1, backgroundColor: 'rgba(0,0,0,0.8)', justifyContent: 'flex-end' },
    container: { borderTopLeftRadius: 24, borderTopRightRadius: 24, height: '80%', padding: 20 },
    header: { flexDirection: 'row', justifyContent: 'space-between', alignItems: 'flex-start', marginBottom: 24 },
    dateNum: { fontSize: 48, fontWeight: 'bold', lineHeight: 56 },
    dateMonth: { fontSize: 18, fontWeight: '500' },
    dateDay: { fontSize: 14, marginTop: 4 },
    closeBtn: { padding: 8, borderRadius: 20 },

    summaryCard: { borderRadius: 16, padding: 16, marginBottom: 24 },
    summaryRow: { flexDirection: 'row', justifyContent: 'space-between' },
    summaryLabel: { fontSize: 12, marginBottom: 4 },
    summaryValue: { fontSize: 16, fontWeight: 'bold' },
    summaryTotal: { fontSize: 20, fontWeight: 'bold' },

    listTitle: { fontSize: 16, fontWeight: 'bold', marginBottom: 12 },
    emptyText: { fontStyle: 'italic', textAlign: 'center', marginTop: 20 },
    itemWrapper: { marginBottom: 12, borderRadius: 12, overflow: 'hidden' }
});
