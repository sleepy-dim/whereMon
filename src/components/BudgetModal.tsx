import { X } from 'lucide-react-native';
import React from 'react';
import { KeyboardAvoidingView, Modal, Platform, ScrollView, StyleSheet, Text, TextInput, TouchableOpacity, View } from 'react-native';
import { Colors, useTheme } from '../theme';
import { Category } from '../types';
import { Icon } from './Icon';

export const BudgetModal = ({
    isOpen,
    onClose,
    categories,
    onUpdateBudget, // To be replaced in App.tsx or handled here
    onBulkUpdateBudgets,
    currencySymbol
}: {
    isOpen: boolean,
    onClose: () => void,
    categories: Category[],
    onUpdateBudget?: (id: string, val: string) => void,
    onBulkUpdateBudgets: (budgets: Record<string, number>) => void,
    currencySymbol: string
}) => {
    const theme = useTheme();
    const colors = Colors[theme];
    const [localBudgets, setLocalBudgets] = React.useState<Record<string, string>>({});

    // Initialize local budgets when modal opens
    React.useEffect(() => {
        if (isOpen) {
            const initial: Record<string, string> = {};
            categories.forEach(c => {
                if (c.type === 'expense') {
                    initial[c.id] = c.budget ? String(c.budget) : '';
                }
            });
            setLocalBudgets(initial);
        }
    }, [isOpen, categories]);

    const handleSave = () => {
        const finalBudgets: Record<string, number> = {};
        Object.entries(localBudgets).forEach(([id, val]) => {
            finalBudgets[id] = parseFloat(val) || 0;
        });
        onBulkUpdateBudgets(finalBudgets);
        onClose();
    };

    return (
        <Modal animationType="slide" transparent={true} visible={isOpen} onRequestClose={onClose}>
            <KeyboardAvoidingView behavior="padding" style={styles.centeredView}>
                <View style={[styles.modalView, { backgroundColor: colors.background }]}>
                    <View style={[styles.header, { borderBottomColor: colors.border }]}>
                        <TouchableOpacity onPress={onClose} style={[styles.closeBtn, { backgroundColor: colors.border }]}>
                            <X size={20} color={colors.text} />
                        </TouchableOpacity>
                        <Text style={[styles.title, { color: colors.text }]}>Monthly Budgets</Text>
                        <View style={{ width: 40 }} />
                    </View>

                    <ScrollView style={styles.body} keyboardShouldPersistTaps="handled">
                        <Text style={[styles.subtitle, { color: colors.textSecondary }]}>Set a monthly spending limit for your expense categories.</Text>
                        <View style={{ gap: 12, paddingBottom: 40 }}>
                            {categories.filter(c => c.type === 'expense' && c.enabled).map(cat => (
                                <View key={cat.id} style={[styles.itemRow, { backgroundColor: colors.card }]}>
                                    <View style={[styles.iconBox, { backgroundColor: cat.color }]}>
                                        <Icon name={cat.icon} size={20} color={theme === 'light' ? '#FFF' : undefined} />
                                    </View>
                                    <Text style={[styles.catName, { color: colors.text }]}>{cat.name}</Text>
                                    <View style={[styles.inputContainer, { borderColor: colors.border, backgroundColor: theme === 'light' ? colors.background : '#00000040' }]}>
                                        <Text style={[styles.currency, { color: colors.textSecondary }]}>{currencySymbol}</Text>
                                        <TextInput
                                            keyboardType="numeric"
                                            placeholder="0"
                                            placeholderTextColor={colors.textSecondary}
                                            style={[styles.input, { color: colors.text }]}
                                            value={localBudgets[cat.id] ?? ''}
                                            onChangeText={(val) => setLocalBudgets(prev => ({ ...prev, [cat.id]: val }))}
                                        />
                                    </View>
                                </View>
                            ))}
                        </View>
                    </ScrollView>

                    <View style={[styles.footer, { borderTopColor: colors.border }]}>
                        <TouchableOpacity onPress={handleSave} style={[styles.saveBtn, { backgroundColor: colors.primary }]}>
                            <Text style={[styles.saveBtnText, { color: '#000' }]}>Done</Text>
                        </TouchableOpacity>
                    </View>
                </View>
            </KeyboardAvoidingView>
        </Modal>
    );
};

const styles = StyleSheet.create({
    centeredView: { flex: 1, justifyContent: 'flex-end', backgroundColor: '#000000cc' },
    modalView: { borderTopLeftRadius: 24, borderTopRightRadius: 24, height: '85%', width: '100%' },
    header: { flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center', padding: 16, borderBottomWidth: 1 },
    closeBtn: { padding: 8, borderRadius: 20 },
    title: { fontSize: 18, fontWeight: 'bold' },
    body: { padding: 20 },
    subtitle: { fontSize: 14, marginBottom: 20 },
    itemRow: { flexDirection: 'row', alignItems: 'center', padding: 12, borderRadius: 12, gap: 12 },
    iconBox: { width: 40, height: 40, borderRadius: 20, alignItems: 'center', justifyContent: 'center' },
    catName: { flex: 1, fontWeight: '500' },
    inputContainer: { flexDirection: 'row', alignItems: 'center', borderRadius: 8, paddingHorizontal: 12, borderWidth: 1 },
    currency: { marginRight: 4 },
    input: { fontWeight: 'bold', width: 60, textAlign: 'right', paddingVertical: 8 },
    footer: { padding: 20, borderTopWidth: 1 },
    saveBtn: { padding: 16, borderRadius: 16, alignItems: 'center' },
    saveBtnText: { fontWeight: 'bold', fontSize: 16 }
});