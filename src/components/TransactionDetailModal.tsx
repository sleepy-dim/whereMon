import { ArrowLeft, Pencil, Trash2 } from 'lucide-react-native';
import React from 'react';
import { Modal, StyleSheet, Text, TouchableOpacity, View } from 'react-native';
import { Colors, useTheme } from '../theme';
import { Category, Transaction } from '../types';
import { formatCurrency, parseLocalDate } from '../utils';
import { Icon } from './Icon';

interface TransactionDetailModalProps {
    visible: boolean;
    onClose: () => void;
    transaction: Transaction | null;
    category: Category | undefined;
    onEdit: (t: Transaction) => void;
    onDelete: (id: string) => void;
    currency: string;
}

export const TransactionDetailModal = ({
    visible,
    onClose,
    transaction,
    category,
    onEdit,
    onDelete,
    currency
}: TransactionDetailModalProps) => {
    const theme = useTheme();
    const colors = Colors[theme];

    if (!transaction) return null;

    const dateObj = parseLocalDate(transaction.date);
    const dateFormatted = dateObj.toLocaleDateString('en-US', { day: 'numeric', month: 'short', year: 'numeric' });
    // Simulate time if not stored (using created ID if timestamp or current)
    // Since we don't store time, we omit it or fake it, but user screenshot shows time. 
    // We'll just show Date for now.

    const isExpense = transaction.type === 'expense';

    return (
        <Modal
            visible={visible}
            animationType="slide"
            presentationStyle="pageSheet"
            onRequestClose={onClose}
        >
            <View style={[styles.container, { backgroundColor: colors.background }]}>
                {/* Header */}
                <View style={styles.header}>
                    <TouchableOpacity onPress={onClose} style={styles.backBtn}>
                        <ArrowLeft size={24} color={colors.text} />
                    </TouchableOpacity>
                    <Text style={[styles.headerTitle, { color: colors.text }]}>Details</Text>
                    <View style={{ width: 40 }} />
                </View>

                {/* Content */}
                <View style={styles.content}>
                    {/* Icon & Name */}
                    <View style={styles.mainInfo}>
                        <View style={[styles.iconLarge, { backgroundColor: category?.color || colors.border }]}>
                            <Icon name={category?.icon || 'MoreHorizontal'} size={32} color="white" />
                        </View>
                        <Text style={[styles.transName, { color: colors.text }]}>{category?.name || 'Unknown'}</Text>
                        {transaction.note ? <Text style={[styles.transNote, { color: colors.textSecondary }]}>{transaction.note}</Text> : null}
                    </View>

                    {/* Details Grid */}
                    <View style={styles.detailsGrid}>
                        <View style={styles.row}>
                            <Text style={[styles.label, { color: colors.textSecondary }]}>Type</Text>
                            <Text style={[styles.value, { color: colors.text }]}>{isExpense ? 'Expense' : 'Income'}</Text>
                        </View>

                        <View style={styles.row}>
                            <Text style={[styles.label, { color: colors.textSecondary }]}>Amount</Text>
                            <Text style={[styles.value, { color: colors.text }]}>{formatCurrency(transaction.amount, currency as any).replace(/[^0-9.]/g, '')}</Text>
                        </View>

                        <View style={styles.row}>
                            <Text style={[styles.label, { color: colors.textSecondary }]}>Date</Text>
                            <View>
                                <Text style={[styles.value, { color: colors.text }]}>{dateFormatted}</Text>
                                {/* Time would go here if we had it */}
                            </View>
                        </View>
                    </View>
                </View>

                {/* Footer Actions */}
                <View style={[styles.footer, { borderTopColor: colors.border }]}>
                    <TouchableOpacity style={styles.actionBtn} onPress={() => { onClose(); onEdit(transaction); }}>
                        <Pencil size={20} color={colors.text} />
                        <Text style={[styles.actionText, { color: colors.text }]}>Edit</Text>
                    </TouchableOpacity>

                    <View style={[styles.divider, { backgroundColor: colors.border }]} />

                    <TouchableOpacity style={styles.actionBtn} onPress={() => { onClose(); onDelete(transaction.id); }}>
                        <Trash2 size={20} color={colors.danger} />
                        <Text style={[styles.actionText, { color: colors.danger }]}>Delete</Text>
                    </TouchableOpacity>
                </View>
            </View>
        </Modal>
    );
};

const styles = StyleSheet.create({
    container: { flex: 1 },
    header: { flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between', padding: 16, marginTop: 10 },
    backBtn: { padding: 8 },
    headerTitle: { fontSize: 18, fontWeight: 'bold' },

    content: { flex: 1, padding: 24, alignItems: 'center' },
    mainInfo: { alignItems: 'center', marginBottom: 48 },
    iconLarge: { width: 80, height: 80, borderRadius: 40, alignItems: 'center', justifyContent: 'center', marginBottom: 16 },
    transName: { fontSize: 24, fontWeight: 'bold' },
    transNote: { fontSize: 16, marginTop: 8 },

    detailsGrid: { width: '100%', gap: 32 },
    row: { flexDirection: 'row', justifyContent: 'space-between', alignItems: 'flex-start' },
    label: { fontSize: 16 },
    value: { fontSize: 16, fontWeight: '500' },

    footer: { flexDirection: 'row', borderTopWidth: 1, paddingVertical: 20 },
    actionBtn: { flex: 1, flexDirection: 'row', alignItems: 'center', justifyContent: 'center', gap: 8 },
    actionText: { fontSize: 16, fontWeight: 'bold' },
    divider: { width: 1, height: '100%' }
});
