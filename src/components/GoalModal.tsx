import { Calendar, X } from 'lucide-react-native';
import React, { useState } from 'react';
import { KeyboardAvoidingView, Modal, Platform, StyleSheet, Text, TextInput, TouchableOpacity, View } from 'react-native';
import { Colors, useTheme } from '../theme';
import { CalendarView } from './CalendarView';

export const GoalModal = ({
    isOpen,
    onClose,
    onSave,
    currencySymbol
}: {
    isOpen: boolean,
    onClose: () => void,
    onSave: (name: string, target: string, targetDate?: string) => void,
    currencySymbol: string
}) => {
    const theme = useTheme();
    const colors = Colors[theme];
    const [name, setName] = useState('');
    const [target, setTarget] = useState('');
    const [targetDate, setTargetDate] = useState('');
    const [showCalendar, setShowCalendar] = useState(false);

    const handleSave = () => {
        onSave(name, target, targetDate || undefined);
        setName('');
        setTarget('');
        setTargetDate('');
        onClose();
    };

    const formatDisplay = (dateStr: string) => {
        if (!dateStr) return 'No deadline';
        const [y, m, d] = dateStr.split('-').map(Number);
        const date = new Date(y, m - 1, d);
        return date.toLocaleDateString('default', { month: 'short', day: 'numeric', year: 'numeric' });
    };

    return (
        <Modal animationType="slide" transparent={true} visible={isOpen} onRequestClose={onClose}>
            <KeyboardAvoidingView behavior={Platform.OS === "ios" ? "padding" : "height"} style={styles.centeredView}>
                <View style={[styles.modalView, { backgroundColor: colors.background }]}>
                    <View style={[styles.header, { borderBottomColor: colors.border }]}>
                        <TouchableOpacity onPress={onClose} style={[styles.closeBtn, { backgroundColor: colors.border }]}>
                            <X size={20} color={colors.textSecondary} />
                        </TouchableOpacity>
                        <Text style={[styles.title, { color: colors.text }]}>Add Savings Goal</Text>
                        <View style={{ width: 40 }} />
                    </View>

                    <View style={styles.body}>
                        <View style={styles.field}>
                            <Text style={[styles.label, { color: colors.textSecondary }]}>Goal Name</Text>
                            <TextInput
                                value={name}
                                onChangeText={setName}
                                placeholder="e.g. New Laptop"
                                placeholderTextColor={colors.textSecondary}
                                style={[styles.inputName, { backgroundColor: colors.card, color: colors.text }]}
                            />
                        </View>
                        <View style={styles.field}>
                            <Text style={[styles.label, { color: colors.textSecondary }]}>Target Amount</Text>
                            <View style={[styles.amountContainer, { backgroundColor: colors.card }]}>
                                <Text style={[styles.currency, { color: colors.textSecondary }]}>{currencySymbol}</Text>
                                <TextInput
                                    value={target}
                                    onChangeText={setTarget}
                                    keyboardType="numeric"
                                    placeholder="0"
                                    placeholderTextColor={colors.textSecondary}
                                    style={[styles.inputAmount, { color: colors.text }]}
                                />
                            </View>
                        </View>
                        <View style={styles.field}>
                            <Text style={[styles.label, { color: colors.textSecondary }]}>Target Date (Optional)</Text>
                            <TouchableOpacity
                                onPress={() => setShowCalendar(true)}
                                style={[styles.dateBtn, { backgroundColor: colors.card }]}
                            >
                                <Calendar size={18} color={colors.textSecondary} />
                                <Text style={[styles.dateText, { color: targetDate ? colors.text : colors.textSecondary }]}>
                                    {formatDisplay(targetDate)}
                                </Text>
                                {targetDate ? (
                                    <TouchableOpacity onPress={() => setTargetDate('')}>
                                        <X size={16} color={colors.textSecondary} />
                                    </TouchableOpacity>
                                ) : null}
                            </TouchableOpacity>
                        </View>
                    </View>

                    <View style={styles.footer}>
                        <TouchableOpacity
                            onPress={handleSave}
                            disabled={!name || !target}
                            style={[styles.saveBtn, { backgroundColor: colors.primary }, (!name || !target) && { opacity: 0.5 }]}
                        >
                            <Text style={[styles.saveBtnText, { color: '#000' }]}>Create Goal</Text>
                        </TouchableOpacity>
                    </View>
                </View>
            </KeyboardAvoidingView>

            {/* Calendar Picker */}
            <Modal visible={showCalendar} transparent animationType="fade" onRequestClose={() => setShowCalendar(false)}>
                <View style={styles.calendarModal}>
                    <View style={[styles.calendarContainer, { backgroundColor: colors.background }]}>
                        <CalendarView
                            viewDate={targetDate ? new Date(targetDate.replace(/-/g, '/')) : new Date()}
                            transactions={[]}
                            selectedSpecificDate={targetDate ? new Date(targetDate.replace(/-/g, '/')) : null}
                            onDayClick={(d: Date) => {
                                const y = d.getFullYear();
                                const m = String(d.getMonth() + 1).padStart(2, '0');
                                const day = String(d.getDate()).padStart(2, '0');
                                setTargetDate(`${y}-${m}-${day}`);
                                setShowCalendar(false);
                            }}
                            onMonthChange={() => {}}
                        />
                    </View>
                </View>
            </Modal>
        </Modal>
    );
};

const styles = StyleSheet.create({
    centeredView: { flex: 1, justifyContent: 'flex-end', backgroundColor: '#000000cc' },
    modalView: { borderTopLeftRadius: 24, borderTopRightRadius: 24, paddingBottom: 20 },
    header: { flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center', padding: 16, borderBottomWidth: 1 },
    closeBtn: { padding: 8, borderRadius: 20 },
    title: { fontSize: 18, fontWeight: 'bold' },
    body: { padding: 24, gap: 24 },
    field: {},
    label: { fontSize: 12, textTransform: 'uppercase', marginBottom: 8 },
    inputName: { padding: 16, borderRadius: 12, fontSize: 18, fontWeight: 'bold' },
    amountContainer: { flexDirection: 'row', alignItems: 'center', padding: 16, borderRadius: 12 },
    currency: { fontSize: 20, fontWeight: 'bold', marginRight: 8 },
    inputAmount: { flex: 1, fontSize: 20, fontWeight: 'bold' },
    dateBtn: { flexDirection: 'row', alignItems: 'center', padding: 14, borderRadius: 12, gap: 10 },
    dateText: { flex: 1, fontSize: 15 },
    footer: { padding: 24, paddingTop: 0 },
    saveBtn: { padding: 16, borderRadius: 16, alignItems: 'center' },
    saveBtnText: { fontWeight: 'bold', fontSize: 16 },
    calendarModal: { flex: 1, backgroundColor: '#000000cc', justifyContent: 'center', padding: 20 },
    calendarContainer: { borderRadius: 16, padding: 16 },
});