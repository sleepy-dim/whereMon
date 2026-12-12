import { Banknote, Bitcoin, Building, Coins, DollarSign, HelpCircle, Save, TrendingUp, X } from 'lucide-react-native';
import React, { useEffect, useState } from 'react';
import { Modal, ScrollView, StyleSheet, Text, TextInput, TouchableOpacity, View } from 'react-native';
import { Colors, useTheme } from '../theme';
import { AppSettings, Asset } from '../types';

export const AssetModal = ({
    isOpen,
    onClose,
    onSave,
    initialData,
    settings
}: {
    isOpen: boolean,
    onClose: () => void,
    onSave: (asset: Omit<Asset, 'id' | 'lastUpdated'>) => void,
    initialData?: Asset | null,
    settings: AppSettings
}) => {
    const theme = useTheme();
    const colors = Colors[theme];

    const [name, setName] = useState('');
    const [amount, setAmount] = useState('');
    const [type, setType] = useState<Asset['type']>('other');
    const [note, setNote] = useState('');

    useEffect(() => {
        if (isOpen) {
            if (initialData) {
                setName(initialData.name);
                setAmount(initialData.amount.toString());
                setType(initialData.type);
                setNote(initialData.note || '');
            } else {
                setName('');
                setAmount('');
                setType('other');
                setNote('');
            }
        }
    }, [isOpen, initialData]);

    const handleSave = () => {
        const val = parseFloat(amount);
        if (!name || isNaN(val)) {
            alert("Please enter a valid name and amount");
            return;
        }
        onSave({
            name,
            amount: val,
            type,
            note
        });
        onClose();
    };

    const assetTypes: { id: Asset['type'], label: string, icon: any, color: string }[] = [
        { id: 'cash', label: 'Cash', icon: Banknote, color: '#4ecdc4' },
        { id: 'crypto', label: 'Crypto', icon: Bitcoin, color: '#f7931a' },
        { id: 'gold', label: 'Gold', icon: Coins, color: '#ffd700' },
        { id: 'stock', label: 'Stock', icon: TrendingUp, color: '#ff6b6b' },
        { id: 'real_estate', label: 'Property', icon: Building, color: '#a0a0a0' },
        { id: 'other', label: 'Other', icon: HelpCircle, color: '#6c5ce7' },
    ];

    // Dynamic Styles based on theme
    const dStyles = {
        background: { backgroundColor: colors.background },
        card: { backgroundColor: colors.card, borderColor: colors.border },
        text: { color: colors.text },
        textSec: { color: colors.textSecondary },
        headerBorder: { borderBottomColor: colors.border },
        input: { backgroundColor: colors.card, color: colors.text, borderColor: colors.border },
        closeBtn: { backgroundColor: colors.border }
    };

    return (
        <Modal animationType="slide" transparent={true} visible={isOpen} onRequestClose={onClose}>
            <View style={styles.centeredView}>
                <View style={[styles.modalView, dStyles.background]}>
                    <View style={[styles.header, dStyles.headerBorder]}>
                        <TouchableOpacity onPress={onClose} style={[styles.closeBtn, dStyles.closeBtn]}>
                            <X size={20} color={colors.text} />
                        </TouchableOpacity>
                        <Text style={[styles.title, dStyles.text]}>{initialData ? 'Edit Asset' : 'Add New Asset'}</Text>
                        <View style={{ width: 40 }} />
                    </View>

                    <ScrollView style={styles.body}>
                        {/* Amount Input */}
                        <View style={styles.inputGroup}>
                            <Text style={[styles.label, dStyles.text]}>Value Amount</Text>
                            <View style={[styles.inputContainer, dStyles.input]}>
                                <DollarSign size={20} color={colors.primary} />
                                <TextInput
                                    style={[styles.input, dStyles.text]}
                                    placeholder="0.00"
                                    placeholderTextColor={colors.textSecondary}
                                    keyboardType="numeric"
                                    value={amount}
                                    onChangeText={setAmount}
                                />
                            </View>
                        </View>

                        {/* Name Input */}
                        <View style={styles.inputGroup}>
                            <Text style={[styles.label, dStyles.text]}>Asset Name</Text>
                            <TextInput
                                style={[styles.inputFn, dStyles.input]}
                                placeholder="e.g. Bitcoin, Apartment, Emergency Fund"
                                placeholderTextColor={colors.textSecondary}
                                value={name}
                                onChangeText={setName}
                            />
                        </View>

                        {/* Type Selection */}
                        <Text style={[styles.label, dStyles.text, { marginTop: 16, marginBottom: 12 }]}>Asset Type</Text>
                        <View style={styles.typeGrid}>
                            {assetTypes.map((t) => (
                                <TouchableOpacity
                                    key={t.id}
                                    onPress={() => setType(t.id)}
                                    style={[
                                        styles.typeBtn,
                                        dStyles.card,
                                        type === t.id && { backgroundColor: t.color, borderColor: t.color }
                                    ]}
                                >
                                    <t.icon size={20} color={type === t.id ? 'white' : t.color} />
                                    <Text style={[
                                        styles.typeLabel,
                                        dStyles.textSec,
                                        type === t.id && { color: 'white', fontWeight: 'bold' }
                                    ]}>{t.label}</Text>
                                </TouchableOpacity>
                            ))}
                        </View>

                        {/* Note Input */}
                        <View style={[styles.inputGroup, { marginTop: 24 }]}>
                            <Text style={[styles.label, dStyles.text]}>Note (Optional)</Text>
                            <TextInput
                                style={[styles.inputFn, dStyles.input, { height: 80, paddingVertical: 12 }]}
                                placeholder="Details..."
                                placeholderTextColor={colors.textSecondary}
                                value={note}
                                onChangeText={setNote}
                                multiline
                            />
                        </View>

                        <TouchableOpacity onPress={handleSave} style={[styles.saveBtn, { backgroundColor: colors.primary }]}>
                            <Save size={20} color="black" />
                            <Text style={styles.saveText}>Save Asset</Text>
                        </TouchableOpacity>
                    </ScrollView>
                </View>
            </View>
        </Modal>
    );
};

const styles = StyleSheet.create({
    centeredView: { flex: 1, justifyContent: 'flex-end', backgroundColor: '#000000cc' },
    modalView: { borderTopLeftRadius: 24, borderTopRightRadius: 24, height: '90%', width: '100%' },
    header: { flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center', padding: 16, borderBottomWidth: 1 },
    closeBtn: { padding: 8, borderRadius: 20 },
    title: { fontSize: 18, fontWeight: 'bold' },
    body: { padding: 20 },
    inputGroup: { marginBottom: 20 },
    label: { fontSize: 14, fontWeight: 'bold', marginBottom: 8, textTransform: 'uppercase', opacity: 0.7 },
    inputContainer: { flexDirection: 'row', alignItems: 'center', borderRadius: 12, paddingHorizontal: 16, height: 56, borderWidth: 1 },
    input: { flex: 1, fontSize: 18, fontWeight: 'bold', marginLeft: 10 },
    inputFn: { borderRadius: 12, paddingHorizontal: 16, height: 56, borderWidth: 1, fontSize: 16 },
    typeGrid: { flexDirection: 'row', flexWrap: 'wrap', gap: 12 },
    typeBtn: { width: '30%', alignItems: 'center', justifyContent: 'center', paddingVertical: 16, borderRadius: 12, borderWidth: 1, gap: 8 },
    typeLabel: { fontSize: 12 },
    saveBtn: { flexDirection: 'row', alignItems: 'center', justifyContent: 'center', padding: 16, borderRadius: 16, marginTop: 20, gap: 8 },
    saveText: { color: 'black', fontSize: 16, fontWeight: 'bold' }
});
