import { Calendar, X } from 'lucide-react-native';
import React, { useState } from 'react';
import { KeyboardAvoidingView, Modal, Platform, ScrollView, StyleSheet, Text, TextInput, TouchableOpacity, View } from 'react-native';
import { Colors, useTheme } from '../theme';
import { formatDateForInput, parseLocalDate } from '../utils';
import { CalendarView } from './CalendarView';

export const DebtModal = ({
    isOpen,
    onClose,
    onSave,
    currencySymbol
}: {
    isOpen: boolean,
    onClose: () => void,
    onSave: (person: string, amount: string, type: 'owes_me' | 'i_owe', date?: string) => void,
    currencySymbol: string
}) => {
    const theme = useTheme();
    const colors = Colors[theme];

    const [person, setPerson] = useState('');
    const [amount, setAmount] = useState('');
    const [type, setType] = useState<'owes_me' | 'i_owe'>('owes_me');
    const [date, setDate] = useState('');
    const [isCalendarOpen, setIsCalendarOpen] = useState(false);

    const handleSave = () => {
        onSave(person, amount, type, date);
        setPerson('');
        setAmount('');
        onClose();
    };

    return (
        <Modal animationType="slide" transparent={true} visible={isOpen} onRequestClose={onClose}>
            <KeyboardAvoidingView behavior={Platform.OS === "ios" ? "padding" : "height"} style={styles.centeredView}>
                <View style={[styles.modalView, { backgroundColor: colors.background }]}>
                    <View style={[styles.header, { borderBottomColor: colors.border }]}>
                        <TouchableOpacity onPress={onClose} style={[styles.closeBtn, { backgroundColor: colors.border }]}>
                            <X size={20} color={colors.text} />
                        </TouchableOpacity>
                        <Text style={[styles.title, { color: colors.text }]}>Add Debt Record</Text>
                        <View style={{ width: 40 }} />
                    </View>

                    <ScrollView style={styles.body}>
                        <View style={[styles.typeSelector, { backgroundColor: colors.card }]}>
                            <TouchableOpacity onPress={() => setType('owes_me')} style={[styles.typeBtn, type === 'owes_me' && { backgroundColor: colors.success }]}>
                                <Text style={[styles.typeText, { color: colors.textSecondary }, type === 'owes_me' && { color: 'white' }]}>Owes Me</Text>
                            </TouchableOpacity>
                            <TouchableOpacity onPress={() => setType('i_owe')} style={[styles.typeBtn, type === 'i_owe' && { backgroundColor: colors.danger }]}>
                                <Text style={[styles.typeText, { color: colors.textSecondary }, type === 'i_owe' && { color: 'white' }]}>I Owe</Text>
                            </TouchableOpacity>
                        </View>

                        <View style={styles.field}>
                            <Text style={[styles.label, { color: colors.textSecondary }]}>Person Name</Text>
                            <TextInput
                                value={person}
                                onChangeText={setPerson}
                                placeholder="e.g. John Doe"
                                placeholderTextColor={colors.textSecondary}
                                style={[styles.input, { backgroundColor: colors.card, color: colors.text }]}
                            />
                        </View>

                        <View style={styles.field}>
                            <Text style={[styles.label, { color: colors.textSecondary }]}>Amount</Text>
                            <View style={[styles.amountContainer, { backgroundColor: colors.card }]}>
                                <Text style={[styles.currency, { color: colors.textSecondary }]}>{currencySymbol}</Text>
                                <TextInput
                                    value={amount}
                                    onChangeText={setAmount}
                                    keyboardType="numeric"
                                    placeholder="0"
                                    placeholderTextColor={colors.textSecondary}
                                    style={[styles.inputAmount, { color: colors.text }]}
                                />
                            </View>
                        </View>

                        <View style={styles.field}>
                            <Text style={[styles.label, { color: colors.textSecondary }]}>Due Date</Text>
                            <TouchableOpacity onPress={() => setIsCalendarOpen(true)} style={[styles.dateBtn, { backgroundColor: colors.card }]}>
                                <Calendar size={20} color={colors.primary} />
                                <Text style={[styles.dateText, { color: colors.text }]}>{date || 'Select Date (Optional)'}</Text>
                            </TouchableOpacity>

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
                                            viewDate={new Date()}
                                            transactions={[]}
                                            selectedSpecificDate={date ? parseLocalDate(date) : null}
                                            onDayClick={(d) => {
                                                setDate(formatDateForInput(d));
                                                setIsCalendarOpen(false);
                                            }}
                                            onMonthChange={() => { }}
                                        />
                                    </View>
                                </View>
                            </Modal>
                        </View>
                    </ScrollView>

                    <View style={[styles.footer, { borderTopColor: colors.border }]}>
                        <TouchableOpacity
                            onPress={handleSave}
                            disabled={!person || !amount}
                            style={[styles.saveBtn, { backgroundColor: colors.primary }, (!person || !amount) && { opacity: 0.5 }]}
                        >
                            <Text style={styles.saveBtnText}>Save Record</Text>
                        </TouchableOpacity>
                    </View>
                </View>
            </KeyboardAvoidingView>
        </Modal>
    );
};

const styles = StyleSheet.create({
    centeredView: { flex: 1, justifyContent: 'flex-end', backgroundColor: '#000000cc' },
    modalView: { borderTopLeftRadius: 24, borderTopRightRadius: 24, maxHeight: '90%' },
    header: { flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center', padding: 16, borderBottomWidth: 1 },
    closeBtn: { padding: 8, borderRadius: 20 },
    title: { fontSize: 18, fontWeight: 'bold' },
    body: { padding: 24, gap: 20 },
    typeSelector: { flexDirection: 'row', borderRadius: 12, padding: 4 },
    typeBtn: { flex: 1, paddingVertical: 12, borderRadius: 8, alignItems: 'center' },
    typeText: { fontWeight: 'bold' },
    field: {},
    label: { fontSize: 12, textTransform: 'uppercase', marginBottom: 8 },
    input: { padding: 16, borderRadius: 12, fontSize: 16 },
    amountContainer: { flexDirection: 'row', alignItems: 'center', padding: 16, borderRadius: 12 },
    currency: { fontSize: 20, fontWeight: 'bold', marginRight: 8 },
    inputAmount: { flex: 1, fontSize: 20, fontWeight: 'bold' },
    footer: { padding: 24, borderTopWidth: 1 },
    saveBtn: { padding: 16, borderRadius: 16, alignItems: 'center' },
    saveBtnText: { color: 'black', fontWeight: 'bold', fontSize: 16 },
    dateBtn: { flexDirection: 'row', alignItems: 'center', padding: 16, borderRadius: 12, gap: 12 },
    dateText: { fontSize: 16 },
    calendarModal: { flex: 1, backgroundColor: '#000000cc', justifyContent: 'center', padding: 20 },
    calendarContainer: { borderRadius: 16, padding: 16 }
});