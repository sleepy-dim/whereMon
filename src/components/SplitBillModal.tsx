import { Check, DollarSign, Percent, User as UserIcon, Users, X } from 'lucide-react-native';
import React, { useEffect, useState } from 'react';
import { Modal, ScrollView, StyleSheet, Switch, Text, TextInput, TouchableOpacity, View } from 'react-native';
import { Colors, useTheme } from '../theme';
import { CurrencyCode } from '../types';
import { formatCurrency } from '../utils';

export const SplitBillModal = ({
    isOpen,
    onClose,
    onSaveShare,
    currency
}: {
    isOpen: boolean,
    onClose: () => void,
    onSaveShare: (amount: number, note: string, createDebt?: boolean, debtors?: string[]) => void,
    currency: CurrencyCode
}) => {
    const theme = useTheme();
    const colors = Colors[theme];

    const [billAmount, setBillAmount] = useState('');
    const [people, setPeople] = useState('2');
    const [tipPercent, setTipPercent] = useState('15');

    // Debt Integration
    const [addToDebt, setAddToDebt] = useState(false);
    const [debtors, setDebtors] = useState<string[]>(['']);

    // Results
    const [resultPerPerson, setResultPerPerson] = useState(0);
    const [resultTotal, setResultTotal] = useState(0);

    useEffect(() => {
        calculate();
    }, [billAmount, people, tipPercent]);

    const calculate = () => {
        const bill = parseFloat(billAmount) || 0;
        let numPeople = parseInt(people) || 1;
        if (numPeople < 1) numPeople = 1;

        const tip = parseFloat(tipPercent) || 0;

        const totalTip = bill * (tip / 100);
        const total = bill + totalTip;
        const perPerson = total / numPeople;

        setResultTotal(total);
        setResultPerPerson(perPerson);
        
        // Adjust debtors array size
        const targetDebtorsCount = Math.max(1, numPeople - 1); // If 2 people, 1 debtor; If 3 people, 2 debtors.
        if (debtors.length !== targetDebtorsCount) {
            setDebtors(prev => {
                const newDebtors = [...prev];
                while (newDebtors.length < targetDebtorsCount) newDebtors.push('');
                while (newDebtors.length > targetDebtorsCount) newDebtors.pop();
                return newDebtors;
            });
        }
    };

    const handleSave = () => {
        if (resultPerPerson > 0) {
            onSaveShare(
                parseFloat(resultPerPerson.toFixed(2)),
                `Split Bill (Total: ${resultTotal.toFixed(2)})`,
                addToDebt,
                addToDebt ? debtors.filter(n => n.trim() !== '') : undefined
            );
            onClose();
            // Reset
            setBillAmount('');
            setPeople('2');
            setAddToDebt(false);
            setDebtors(['']);
        }
    };

    if (!isOpen) return null;

    return (
        <Modal animationType="slide" transparent={true} visible={isOpen} onRequestClose={onClose}>
            <View style={styles.centeredView}>
                <View style={[styles.modalView, { backgroundColor: colors.background }]}>
                    <View style={[styles.header, { borderBottomColor: colors.border }]}>
                        <TouchableOpacity onPress={onClose} style={[styles.closeBtn, { backgroundColor: colors.border }]}>
                            <X size={20} color={colors.text} />
                        </TouchableOpacity>
                        <Text style={[styles.title, { color: colors.text }]}>Split Bill</Text>
                        <View style={{ width: 40 }} />
                    </View>

                    <ScrollView style={styles.body}>
                        {/* Bill Amount */}
                        <Text style={[styles.label, { color: colors.textSecondary }]}>Bill Amount</Text>
                        <View style={[styles.inputRow, { backgroundColor: colors.card }]}>
                            <DollarSign size={20} color={colors.primary} />
                            <TextInput
                                value={billAmount}
                                onChangeText={setBillAmount}
                                keyboardType="numeric"
                                style={[styles.input, { color: colors.text }]}
                                placeholder="0.00"
                                placeholderTextColor={colors.textSecondary}
                                autoFocus
                            />
                        </View>

                        {/* Tip % */}
                        <Text style={[styles.label, { color: colors.textSecondary }]}>Tip Percentage (%)</Text>
                        <View style={styles.tipRow}>
                            {[0, 10, 15, 18, 20].map(p => (
                                <TouchableOpacity
                                    key={p}
                                    onPress={() => setTipPercent(p.toString())}
                                    style={[styles.tipBtn, { backgroundColor: colors.card, borderColor: colors.border }, tipPercent === p.toString() && [styles.tipBtnActive, { backgroundColor: colors.primary, borderColor: colors.primary }]]}
                                >
                                    <Text style={[styles.tipText, { color: colors.textSecondary }, tipPercent === p.toString() && styles.tipTextActive]}>{p}%</Text>
                                </TouchableOpacity>
                            ))}
                        </View>
                        <View style={[styles.inputRow, { backgroundColor: colors.card }]}>
                            <Percent size={20} color={colors.textSecondary} />
                            <TextInput
                                value={tipPercent}
                                onChangeText={setTipPercent}
                                keyboardType="numeric"
                                style={[styles.input, { color: colors.text }]}
                                placeholder="Custom Tip"
                                placeholderTextColor={colors.textSecondary}
                            />
                        </View>

                        {/* People */}
                        <Text style={[styles.label, { color: colors.textSecondary }]}>Number of People</Text>
                        <View style={[styles.splitRow, { backgroundColor: colors.card }]}>
                            <TouchableOpacity onPress={() => setPeople(Math.max(1, parseInt(people || '1') - 1).toString())} style={[styles.circleBtn, { backgroundColor: colors.border }]}>
                                <Text style={[styles.circleText, { color: colors.text }]}>-</Text>
                            </TouchableOpacity>
                            <View style={styles.peopleDisplay}>
                                <Users size={20} color={colors.text} />
                                <TextInput
                                    value={people}
                                    onChangeText={setPeople}
                                    keyboardType="numeric"
                                    style={[styles.peopleInput, { color: colors.text }]}
                                />
                            </View>
                            <TouchableOpacity onPress={() => setPeople((parseInt(people || '1') + 1).toString())} style={[styles.circleBtn, { backgroundColor: colors.border }]}>
                                <Text style={[styles.circleText, { color: colors.text }]}>+</Text>
                            </TouchableOpacity>
                        </View>

                        {/* Result Card */}
                        <View style={[styles.resultCard, { backgroundColor: colors.card, borderColor: colors.border }]}>
                            <View style={styles.resultRow}>
                                <Text style={[styles.resultLabel, { color: colors.textSecondary }]}>Total Bill</Text>
                                <Text style={[styles.resultVal, { color: colors.textSecondary }]}>{formatCurrency(resultTotal, currency)}</Text>
                            </View>
                            <View style={[styles.divider, { backgroundColor: colors.border }]} />
                            <View style={styles.resultRowMain}>
                                <Text style={[styles.resultLabelMain, { color: colors.text }]}>Per Person</Text>
                                <Text style={[styles.resultValMain, { color: colors.primary }]}>{formatCurrency(resultPerPerson, currency)}</Text>
                            </View>
                        </View>

                        {/* Debt Integration */}
                        <View style={[styles.debtContainer, { backgroundColor: colors.card, borderColor: colors.border }]}>
                            <View style={styles.debtHeaderRow}>
                                <View style={{ flex: 1 }}>
                                    <Text style={[styles.debtTitle, { color: colors.text }]}>Add to Debt Tracker</Text>
                                    <Text style={[styles.debtSub, { color: colors.textSecondary }]}>Automatically create "Owes Me" records</Text>
                                </View>
                                <Switch
                                    value={addToDebt}
                                    onValueChange={setAddToDebt}
                                    trackColor={{ false: colors.border, true: colors.primary }}
                                    thumbColor={addToDebt ? '#000' : '#888'}
                                />
                            </View>

                            {addToDebt && parseInt(people) > 1 && debtors.map((name, index) => (
                                <View key={index} style={[styles.inputRow, { marginTop: 12, backgroundColor: theme === 'dark' ? '#111' : '#e8e8e8' }]}>
                                    <UserIcon size={20} color={colors.textSecondary} />
                                    <TextInput
                                        value={name}
                                        onChangeText={(text) => {
                                            const newDebtors = [...debtors];
                                            newDebtors[index] = text;
                                            setDebtors(newDebtors);
                                        }}
                                        style={[styles.input, { fontSize: 16, fontWeight: 'normal', color: colors.text }]}
                                        placeholder={`Who owes you this? (Person ${index + 1})`}
                                        placeholderTextColor={colors.textSecondary}
                                    />
                                </View>
                            ))}
                        </View>

                        <TouchableOpacity onPress={handleSave} style={[styles.saveBtn, { backgroundColor: colors.primary }]}>
                            <Check size={20} color="black" />
                            <Text style={styles.saveBtnText}>Save My Share</Text>
                        </TouchableOpacity>

                    </ScrollView>
                </View>
            </View>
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
    label: { fontSize: 12, textTransform: 'uppercase', marginBottom: 8, marginTop: 12 },
    inputRow: { flexDirection: 'row', alignItems: 'center', padding: 16, borderRadius: 12, gap: 12 },
    input: { flex: 1, fontSize: 20, fontWeight: 'bold' },
    tipRow: { flexDirection: 'row', gap: 8, marginBottom: 12 },
    tipBtn: { paddingVertical: 8, paddingHorizontal: 16, borderRadius: 20, borderWidth: 1 },
    tipBtnActive: {},
    tipText: { fontWeight: 'bold' },
    tipTextActive: { color: 'black' },
    splitRow: { flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between', padding: 8, borderRadius: 12 },
    circleBtn: { width: 44, height: 44, borderRadius: 22, alignItems: 'center', justifyContent: 'center' },
    circleText: { fontSize: 24, fontWeight: 'bold' },
    peopleDisplay: { flexDirection: 'row', alignItems: 'center', gap: 8 },
    peopleInput: { fontSize: 24, fontWeight: 'bold', width: 50, textAlign: 'center' },

    resultCard: { padding: 20, borderRadius: 16, marginTop: 32, borderWidth: 1 },
    resultRow: { flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center', marginBottom: 12 },
    resultLabel: {},
    resultVal: { fontWeight: 'bold', fontSize: 16 },
    divider: { height: 1, marginBottom: 16 },
    resultRowMain: { flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center' },
    resultLabelMain: { fontSize: 18, fontWeight: 'bold' },
    resultValMain: { fontSize: 28, fontWeight: 'bold' },

    saveBtn: { flexDirection: 'row', alignItems: 'center', justifyContent: 'center', gap: 8, padding: 16, borderRadius: 16, marginTop: 24, marginBottom: 40 },
    saveBtnText: { color: 'black', fontWeight: 'bold', fontSize: 16 },

    debtContainer: { padding: 16, borderRadius: 16, marginTop: 16, borderWidth: 1 },
    debtHeaderRow: { flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center' },
    debtTitle: { fontWeight: 'bold', fontSize: 14 },
    debtSub: { fontSize: 11, marginTop: 4 }
});
