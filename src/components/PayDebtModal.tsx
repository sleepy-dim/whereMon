import { Calendar, CreditCard, Pencil, Trash2, X } from 'lucide-react-native';
import React, { useEffect, useState } from 'react';
import { Alert, KeyboardAvoidingView, Modal, Platform, ScrollView, StyleSheet, Switch, Text, TextInput, TouchableOpacity, View } from 'react-native';
import { Colors, useTheme } from '../theme';
import { Debt } from '../types';
import { formatDateForInput, parseLocalDate } from '../utils';
import { CalendarView } from './CalendarView';

export const PayDebtModal = ({
    isOpen,
    onClose,
    debt,
    onSave,
    onDelete,
    onForceComplete,
    onEdit,
    currencySymbol
}: {
    isOpen: boolean,
    onClose: () => void,
    debt: Debt | null,
    onSave: (id: string, amount: number, syncWallet: boolean) => void,
    onDelete: (id: string) => void,
    onForceComplete: (id: string) => void,
    onEdit: (id: string, updates: { amount?: number; dueDate?: string; reminderEnabled?: boolean }) => void,
    currencySymbol: string
}) => {
    const theme = useTheme();
    const colors = Colors[theme];

    const [amount, setAmount] = useState('');
    const [isEditing, setIsEditing] = useState(false);
    const [editAmount, setEditAmount] = useState('');
    const [editDate, setEditDate] = useState('');
    const [isCalendarOpen, setIsCalendarOpen] = useState(false);
    const [syncWallet, setSyncWallet] = useState(false);

    useEffect(() => {
        if (isOpen && debt) {
            setAmount('');
            setIsEditing(false);
            setEditAmount(debt.amount.toString());
            setEditDate(debt.dueDate || '');
            setSyncWallet(false);
        }
    }, [isOpen, debt]);

    const handleSave = () => {
        const val = parseFloat(amount);
        if (debt && !isNaN(val) && val > 0) {
            onSave(debt.id, val, syncWallet);
            onClose();
        }
    };

    const handleEdit = () => {
        if (!debt) return;
        const newAmount = parseFloat(editAmount);
        if (isNaN(newAmount) || newAmount <= 0) {
            Alert.alert("Invalid Amount", "Please enter a valid amount.");
            return;
        }
        onEdit(debt.id, { amount: newAmount, dueDate: editDate || undefined });
        setIsEditing(false);
    };

    const handleLongPress = () => {
        if (!debt) return;
        Alert.alert(
            "Mark as Settled",
            "This will mark the debt as fully completed regardless of the remaining balance. Do you want to continue?",
            [
                { text: "Cancel", style: "cancel" },
                {
                    text: "Mark Completed", onPress: () => {
                        onForceComplete(debt.id);
                        onClose();
                    }
                }
            ]
        );
    };

    const handlePreset = (val: number) => {
        if (debt) {
            onSave(debt.id, val, syncWallet);
            onClose();
        }
    };

    const handleDelete = () => {
        if (debt) {
            onDelete(debt.id);
            onClose();
        }
    };

    if (!debt) return null;

    const isOwesMe = debt.type === 'owes_me';
    const remaining = debt.amount - (debt.paidAmount || 0);

    return (
        <Modal animationType="slide" transparent={true} visible={isOpen} onRequestClose={onClose}>
            <KeyboardAvoidingView behavior={Platform.OS === "ios" ? "padding" : "height"} style={styles.centeredView}>
                <View style={[styles.modalView, { backgroundColor: colors.background }]}>
                    <View style={[styles.header, { borderBottomColor: colors.border }]}>
                        <TouchableOpacity onPress={onClose} style={[styles.closeBtn, { backgroundColor: colors.border }]}>
                            <X size={20} color={colors.text} />
                        </TouchableOpacity>
                        <Text style={[styles.title, { color: colors.text }]}>{isOwesMe ? 'Receive Payment' : 'Repay Debt'}</Text>
                        <View style={{ flexDirection: 'row', gap: 8 }}>
                            <TouchableOpacity onPress={() => setIsEditing(!isEditing)} style={styles.headerBtn}>
                                <Pencil size={18} color={isEditing ? colors.primary : colors.textSecondary} />
                            </TouchableOpacity>
                            <TouchableOpacity onPress={handleDelete} style={styles.headerBtn}>
                                <Trash2 size={18} color={colors.danger} />
                            </TouchableOpacity>
                        </View>
                    </View>

                    <ScrollView style={styles.body} contentContainerStyle={{ gap: 24 }}>
                        {/* Debt Info Card */}
                        <View style={[styles.infoCard, { backgroundColor: colors.card }]}>
                            <View style={[styles.infoHeader, { borderBottomColor: colors.border }]}>
                                <View style={[styles.iconBox, { backgroundColor: isOwesMe ? colors.success : colors.danger }]}>
                                    <CreditCard size={20} color="white" />
                                </View>
                                <Text style={[styles.personName, { color: colors.text }]} numberOfLines={1}>{debt.person}</Text>
                            </View>

                            <View style={styles.statsContainer}>
                                <View style={styles.statBox}>
                                    <Text style={[styles.statLabel, { color: colors.textSecondary }]}>Remaining</Text>
                                    <Text style={[styles.statValue, { color: isOwesMe ? colors.success : colors.danger }]}>
                                        {currencySymbol}{remaining}
                                    </Text>
                                </View>
                                <View style={[styles.statDivider, { backgroundColor: colors.border }]} />
                                <View style={styles.statBox}>
                                    <Text style={[styles.statLabel, { color: colors.textSecondary }]}>Total Loan</Text>
                                    <Text style={[styles.statValue, { color: colors.text }]}>{currencySymbol}{debt.amount}</Text>
                                </View>
                            </View>
                            {debt.dueDate ? (
                                <View style={[styles.dueDateBar, { borderTopColor: colors.border }]}>
                                    <Calendar size={14} color={colors.textSecondary} />
                                    <Text style={[styles.dueDateText, { color: colors.textSecondary }]}>Due: {debt.dueDate}</Text>
                                </View>
                            ) : null}
                            <View style={[styles.reminderRow, { borderTopColor: colors.border }]}>
                                <Text style={[styles.reminderLabel, { color: colors.textSecondary }]}>🔔 Reminder</Text>
                                <Switch
                                    value={debt.reminderEnabled !== false}
                                    onValueChange={(val) => onEdit(debt.id, { reminderEnabled: val })}
                                    trackColor={{ false: colors.border, true: colors.primary }}
                                    thumbColor="#fff"
                                />
                            </View>
                        </View>

                        {/* Edit Section */}
                        {isEditing && (
                            <View style={[styles.editSection, { backgroundColor: colors.card, borderColor: colors.primary }]}>
                                <Text style={[styles.editSectionTitle, { color: colors.primary }]}>Edit Debt</Text>

                                <View style={{ gap: 12 }}>
                                    <View>
                                        <Text style={[styles.label, { color: colors.textSecondary }]}>Total Amount</Text>
                                        <View style={[styles.amountContainer, { backgroundColor: colors.background }]}>
                                            <Text style={[styles.currency, { color: colors.textSecondary }]}>{currencySymbol}</Text>
                                            <TextInput
                                                value={editAmount}
                                                onChangeText={setEditAmount}
                                                keyboardType="numeric"
                                                placeholder="0"
                                                placeholderTextColor={colors.textSecondary}
                                                style={[styles.inputAmount, { color: colors.text }]}
                                            />
                                        </View>
                                    </View>

                                    <View>
                                        <Text style={[styles.label, { color: colors.textSecondary }]}>Due Date</Text>
                                        <TouchableOpacity onPress={() => setIsCalendarOpen(true)} style={[styles.dateBtn, { backgroundColor: colors.background }]}>
                                            <Calendar size={18} color={colors.primary} />
                                            <Text style={[styles.dateText, { color: editDate ? colors.text : colors.textSecondary }]}>
                                                {editDate || 'No due date set'}
                                            </Text>
                                            {editDate ? (
                                                <TouchableOpacity onPress={() => setEditDate('')} hitSlop={{ top: 10, bottom: 10, left: 10, right: 10 }}>
                                                    <X size={16} color={colors.textSecondary} />
                                                </TouchableOpacity>
                                            ) : null}
                                        </TouchableOpacity>
                                    </View>

                                    <TouchableOpacity onPress={handleEdit} style={[styles.editSaveBtn, { backgroundColor: colors.primary }]}>
                                        <Text style={styles.editSaveBtnText}>Save Changes</Text>
                                    </TouchableOpacity>
                                </View>

                                {/* Calendar Picker Modal */}
                                <Modal visible={isCalendarOpen} transparent={true} animationType="fade">
                                    <View style={styles.calendarModal}>
                                        <View style={[styles.calendarContainer, { backgroundColor: colors.background }]}>
                                            <View style={{ flexDirection: 'row', justifyContent: 'space-between', marginBottom: 16 }}>
                                                <Text style={{ color: colors.text, fontWeight: 'bold' }}>Select Due Date</Text>
                                                <TouchableOpacity onPress={() => setIsCalendarOpen(false)}>
                                                    <X size={20} color={colors.text} />
                                                </TouchableOpacity>
                                            </View>
                                            <CalendarView
                                                viewDate={editDate ? parseLocalDate(editDate) : new Date()}
                                                transactions={[]}
                                                selectedSpecificDate={editDate ? parseLocalDate(editDate) : null}
                                                onDayClick={(d) => {
                                                    setEditDate(formatDateForInput(d));
                                                    setIsCalendarOpen(false);
                                                }}
                                                onMonthChange={() => { }}
                                            />
                                        </View>
                                    </View>
                                </Modal>
                            </View>
                        )}

                        {/* Payment Section - only show when not editing */}
                        {!isEditing && (
                            <>
                                <View>
                                    <Text style={[styles.label, { color: colors.textSecondary }]}>Quick Amount</Text>
                                    <View style={styles.presetRow}>
                                        {(() => {
                                            let presets = [100, 500, 1000];
                                            if (remaining <= 50) presets = [10, 25, 50];
                                            else if (remaining <= 100) presets = [20, 50, 100];
                                            else if (remaining <= 500) presets = [50, 100, 250];
                                            else if (remaining <= 1000) presets = [100, 250, 500];
                                            else if (remaining <= 5000) presets = [500, 1000, 2500];
                                            else presets = [1000, 2500, 5000];

                                            return presets.map((val) => (
                                                <TouchableOpacity key={val} onPress={() => handlePreset(val)} style={[styles.presetBtn, { backgroundColor: colors.card, borderColor: colors.border }]}>
                                                    <Text style={[styles.presetText, { color: colors.text }]}>+{currencySymbol}{val}</Text>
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
                            </>
                        )}
                    </ScrollView>

                    {!isEditing && (
                        <View style={styles.footer}>
                            <TouchableOpacity
                                onPress={handleSave}
                                onLongPress={handleLongPress}
                                activeOpacity={0.7}
                                style={[styles.saveBtn, { backgroundColor: isOwesMe ? colors.success : colors.danger, opacity: amount ? 1 : 0.6 }]}
                            >
                                <Text style={styles.saveBtnText}>{isOwesMe ? 'Confirm Receipt' : 'Confirm Payment'}</Text>
                                <Text style={styles.saveBtnSubText}>Tap to pay • Long press to complete</Text>
                            </TouchableOpacity>
                        </View>
                    )}
                </View>
            </KeyboardAvoidingView>
        </Modal>
    );
};

const styles = StyleSheet.create({
    centeredView: { flex: 1, justifyContent: 'flex-end', backgroundColor: '#000000cc' },
    modalView: { borderTopLeftRadius: 24, borderTopRightRadius: 24, paddingBottom: 20, maxHeight: '90%' },
    header: { flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center', padding: 16, borderBottomWidth: 1 },
    closeBtn: { padding: 8, borderRadius: 20 },
    headerBtn: { padding: 8 },
    title: { fontSize: 18, fontWeight: 'bold' },
    body: { padding: 24 },

    // Info Card
    infoCard: { borderRadius: 16, overflow: 'hidden' },
    infoHeader: { flexDirection: 'row', alignItems: 'center', padding: 16, borderBottomWidth: 1, gap: 12 },
    iconBox: { width: 36, height: 36, borderRadius: 18, alignItems: 'center', justifyContent: 'center' },
    personName: { fontSize: 18, fontWeight: 'bold', flex: 1 },
    statsContainer: { flexDirection: 'row', padding: 16 },
    statBox: { flex: 1, alignItems: 'center' },
    statLabel: { fontSize: 12, marginBottom: 4, textTransform: 'uppercase' },
    statValue: { fontSize: 20, fontWeight: 'bold' },
    statDivider: { width: 1 },
    dueDateBar: { flexDirection: 'row', alignItems: 'center', gap: 8, paddingHorizontal: 16, paddingVertical: 10, borderTopWidth: 1 },
    dueDateText: { fontSize: 13 },

    // Edit Section
    editSection: { borderRadius: 16, padding: 16, borderWidth: 1 },
    editSectionTitle: { fontSize: 14, fontWeight: 'bold', textTransform: 'uppercase', marginBottom: 12 },
    editSaveBtn: { padding: 14, borderRadius: 12, alignItems: 'center', marginTop: 4 },
    editSaveBtnText: { color: 'black', fontWeight: 'bold', fontSize: 15 },

    // Shared
    label: { fontSize: 12, textTransform: 'uppercase', marginBottom: 8 },
    presetRow: { flexDirection: 'row', gap: 12 },
    presetBtn: { flex: 1, paddingVertical: 16, borderRadius: 12, alignItems: 'center', borderWidth: 1 },
    presetText: { fontSize: 16, fontWeight: 'bold' },
    amountContainer: { flexDirection: 'row', alignItems: 'center', padding: 16, borderRadius: 12 },
    currency: { fontSize: 24, fontWeight: 'bold', marginRight: 8 },
    inputAmount: { flex: 1, fontSize: 24, fontWeight: 'bold' },
    dateBtn: { flexDirection: 'row', alignItems: 'center', padding: 14, borderRadius: 12, gap: 10 },
    dateText: { fontSize: 15, flex: 1 },
    footer: { padding: 24, paddingTop: 0 },
    saveBtn: { padding: 16, borderRadius: 16, alignItems: 'center', gap: 2 },
    saveBtnText: { color: 'white', fontWeight: 'bold', fontSize: 16 },
    saveBtnSubText: { color: 'rgba(255,255,255,0.7)', fontSize: 11 },
    calendarModal: { flex: 1, backgroundColor: '#000000cc', justifyContent: 'center', padding: 20 },
    calendarContainer: { borderRadius: 16, padding: 16 },
    reminderRow: { flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between', paddingHorizontal: 16, paddingVertical: 10, borderTopWidth: 1 },
    reminderLabel: { fontSize: 14 },
});
