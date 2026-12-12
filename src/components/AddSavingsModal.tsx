import { TrendingUp, X } from 'lucide-react-native';
import React, { useEffect, useState } from 'react';
import { KeyboardAvoidingView, Modal, Platform, ScrollView, StyleSheet, Switch, Text, TextInput, TouchableOpacity, View } from 'react-native';
import { Colors, useTheme } from '../theme';
import { SavingsGoal } from '../types';

export const AddSavingsModal = ({
    isOpen,
    onClose,
    goal,
    onSave,
    currencySymbol
}: {
    isOpen: boolean,
    onClose: () => void,
    goal: SavingsGoal | null,
    onSave: (id: string, amount: number, syncWallet: boolean) => void,
    currencySymbol: string
}) => {
    const theme = useTheme();
    const colors = Colors[theme];
    const [amount, setAmount] = useState('');
    const [syncWallet, setSyncWallet] = useState(false);

    useEffect(() => {
        if (isOpen) {
            setAmount('');
            setSyncWallet(false);
        }
    }, [isOpen]);

    const handleSave = () => {
        const val = parseFloat(amount);
        if (goal && !isNaN(val) && val > 0) {
            onSave(goal.id, val, syncWallet);
            onClose();
        }
    };

    const handlePreset = (val: number) => {
        if (goal) {
            onSave(goal.id, val, syncWallet);
            onClose();
        }
    };

    if (!goal) return null;

    return (
        <Modal animationType="slide" transparent={true} visible={isOpen} onRequestClose={onClose}>
            <KeyboardAvoidingView behavior={Platform.OS === "ios" ? "padding" : "height"} style={styles.centeredView}>
                <View style={[styles.modalView, { backgroundColor: colors.background }]}>
                    <View style={[styles.header, { borderBottomColor: colors.border }]}>
                        <TouchableOpacity onPress={onClose} style={[styles.closeBtn, { backgroundColor: colors.border }]}>
                            <X size={20} color={colors.text} />
                        </TouchableOpacity>
                        <Text style={[styles.title, { color: colors.text }]}>Add to Savings</Text>
                        <View style={{ width: 40 }} />
                    </View>

                    <ScrollView style={styles.body} contentContainerStyle={{ gap: 20 }}>
                        <View style={[styles.goalInfo, { backgroundColor: colors.card }]}>
                            <View style={[styles.iconBox, { backgroundColor: goal.color }]}>
                                <TrendingUp size={24} color="#FFF" />
                            </View>
                            <View style={styles.textWrapper}>
                                <Text style={[styles.goalName, { color: colors.text }]} numberOfLines={1}>{goal.name}</Text>
                                <Text style={[styles.goalTarget, { color: colors.textSecondary }]}>Target: {currencySymbol}{goal.targetAmount}</Text>
                            </View>
                        </View>

                        <View>
                            <Text style={[styles.label, { color: colors.textSecondary }]}>Quick Add</Text>
                            <View style={styles.presetRow}>
                                {(() => {
                                    const remaining = goal.targetAmount - goal.currentAmount;
                                    let presets = [100, 500, 1000];
                                    if (remaining <= 100) presets = [10, 25, 50];
                                    else if (remaining <= 500) presets = [50, 100, 250];
                                    else if (remaining <= 1000) presets = [100, 250, 500];
                                    else if (remaining <= 5000) presets = [500, 1000, 2500];
                                    else presets = [1000, 2500, 5000];

                                    return presets.map((val) => (
                                        <TouchableOpacity key={val} onPress={() => handlePreset(val)} style={[styles.presetBtn, { backgroundColor: colors.card, borderColor: colors.border }]}>
                                            <Text style={[styles.presetText, { color: colors.primary }]}>+{currencySymbol}{val}</Text>
                                        </TouchableOpacity>
                                    ));
                                })()}
                            </View>
                        </View>

                        <View>
                            <Text style={[styles.label, { color: colors.textSecondary }]}>Custom Amount</Text>
                            <View style={[styles.amountContainer, { backgroundColor: colors.card }]}>
                                <Text style={[styles.currency, { color: colors.textSecondary }]}>{currencySymbol}</Text>
                                <TextInput
                                    value={amount}
                                    onChangeText={setAmount}
                                    keyboardType="numeric"
                                    placeholder="0"
                                    placeholderTextColor={colors.textSecondary}
                                    style={[styles.inputAmount, { color: colors.text }]}
                                    autoFocus
                                />
                            </View>
                        </View>
                        
                        <View style={[styles.reminderRow, { borderTopWidth: 0, marginTop: 8, paddingHorizontal: 0 }]}>
                            <View>
                                <Text style={[styles.reminderLabel, { color: colors.text }]}>Sync with Wallet</Text>
                                <Text style={{ color: colors.textSecondary, fontSize: 12, marginTop: 2 }}>Auto-add an expense transaction</Text>
                            </View>
                            <Switch
                                value={syncWallet}
                                onValueChange={setSyncWallet}
                                trackColor={{ false: colors.border, true: colors.primary }}
                                thumbColor="#fff"
                            />
                        </View>
                    </ScrollView>

                    <View style={styles.footer}>
                        <TouchableOpacity
                            onPress={handleSave}
                            disabled={!amount}
                            style={[styles.saveBtn, { backgroundColor: colors.primary }, !amount && { opacity: 0.5 }]}
                        >
                            <Text style={[styles.saveBtnText, { color: '#000' }]}>Add Funds</Text>
                        </TouchableOpacity>
                    </View>
                </View>
            </KeyboardAvoidingView>
        </Modal>
    );
};

const styles = StyleSheet.create({
    centeredView: { flex: 1, justifyContent: 'flex-end', backgroundColor: '#000000cc' },
    modalView: { borderTopLeftRadius: 24, borderTopRightRadius: 24, paddingBottom: 20, maxHeight: '80%' },
    header: { flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center', padding: 16, borderBottomWidth: 1 },
    closeBtn: { padding: 8, borderRadius: 20 },
    title: { fontSize: 18, fontWeight: 'bold' },
    body: { padding: 24 },
    goalInfo: { flexDirection: 'row', alignItems: 'center', gap: 16, marginBottom: 12, padding: 16, borderRadius: 16 },
    iconBox: { width: 48, height: 48, borderRadius: 24, alignItems: 'center', justifyContent: 'center' },
    textWrapper: { flex: 1 },
    goalName: { fontSize: 18, fontWeight: 'bold' },
    goalTarget: { fontSize: 14 },
    label: { fontSize: 12, textTransform: 'uppercase', marginBottom: 8 },
    presetRow: { flexDirection: 'row', gap: 12 },
    presetBtn: { flex: 1, paddingVertical: 16, borderRadius: 12, alignItems: 'center', borderWidth: 1 },
    presetText: { fontSize: 16, fontWeight: 'bold' },
    amountContainer: { flexDirection: 'row', alignItems: 'center', padding: 16, borderRadius: 12 },
    currency: { fontSize: 24, fontWeight: 'bold', marginRight: 8 },
    inputAmount: { flex: 1, fontSize: 24, fontWeight: 'bold' },
    footer: { padding: 24, paddingTop: 0 },
    saveBtn: { padding: 16, borderRadius: 16, alignItems: 'center' },
    saveBtnText: { fontWeight: 'bold', fontSize: 16 },
    reminderRow: { flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between', paddingHorizontal: 16, paddingVertical: 10, borderTopWidth: 1 },
    reminderLabel: { fontSize: 14 }
});
