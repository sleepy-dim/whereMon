import { Banknote, Building, Coins, CreditCard, Landmark, PiggyBank, Plus, Save, Wallet as WalletIcon, X } from 'lucide-react-native';
import React, { useEffect, useState } from 'react';
import { Modal, ScrollView, StyleSheet, Text, TextInput, TouchableOpacity, View } from 'react-native';
import { runOnJS } from 'react-native-reanimated';
import ColorPicker, { HueSlider, OpacitySlider, Panel1, Preview } from 'reanimated-color-picker';
import { Colors, useTheme } from '../theme';
import { AppSettings, Wallet } from '../types';

export const WalletsModal = ({
    isOpen,
    onClose,
    onSave,
    initialData,
    settings
}: {
    isOpen: boolean,
    onClose: () => void,
    onSave: (wallet: Omit<Wallet, 'id' | 'balance'>) => void,
    initialData?: Wallet | null,
    settings: AppSettings
}) => {
    const theme = useTheme();
    const colors = Colors[theme];

    const [name, setName] = useState('');
    const [iconName, setIconName] = useState('Wallet');
    const [color, setColor] = useState('#4ecdc4');
    const [excludeFromTotal, setExcludeFromTotal] = useState(false);
    const [showColorPicker, setShowColorPicker] = useState(false);

    useEffect(() => {
        if (isOpen) {
            if (initialData) {
                setName(initialData.name);
                setIconName(initialData.icon);
                setColor(initialData.color);
                setExcludeFromTotal(initialData.excludeFromTotal);
            } else {
                setName('');
                setIconName('Wallet');
                setColor('#4ecdc4');
                setExcludeFromTotal(false);
            }
        }
    }, [isOpen, initialData]);

    const handleSave = () => {
        if (!name.trim()) {
            alert("Please enter a valid wallet name");
            return;
        }
        onSave({
            name: name.trim(),
            icon: iconName,
            color,
            excludeFromTotal
        });
        onClose();
    };

    const iconOptions = [
        { name: 'Wallet', icon: WalletIcon },
        { name: 'CreditCard', icon: CreditCard },
        { name: 'Banknote', icon: Banknote },
        { name: 'Landmark', icon: Landmark },
        { name: 'PiggyBank', icon: PiggyBank },
        { name: 'Coins', icon: Coins },
        { name: 'Building', icon: Building },
    ];

    const colorOptions = ['#4ecdc4', '#ff6b6b', '#f7931a', '#6c5ce7', '#a0a0a0', '#ffd700', '#00cec9', '#fd79a8'];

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
                        <Text style={[styles.title, dStyles.text]}>{initialData ? 'Edit Account' : 'Add New Account'}</Text>
                        <View style={{ width: 40 }} />
                    </View>

                    <ScrollView style={styles.body}>
                        {/* Name Input */}
                        <View style={styles.inputGroup}>
                            <Text style={[styles.label, dStyles.text]}>Account Name</Text>
                            <TextInput
                                style={[styles.inputFn, dStyles.input]}
                                placeholder="e.g. Chase Bank, Cash, Amex"
                                placeholderTextColor={colors.textSecondary}
                                value={name}
                                onChangeText={setName}
                            />
                        </View>

                        {/* Icon Selection */}
                        <Text style={[styles.label, dStyles.text, { marginTop: 16, marginBottom: 12 }]}>Icon</Text>
                        <View style={styles.grid}>
                            {iconOptions.map((opt) => (
                                <TouchableOpacity
                                    key={opt.name}
                                    onPress={() => setIconName(opt.name)}
                                    style={[
                                        styles.iconBtn,
                                        dStyles.card,
                                        iconName === opt.name && { backgroundColor: color, borderColor: color }
                                    ]}
                                >
                                    <opt.icon size={24} color={iconName === opt.name ? 'white' : colors.text} />
                                </TouchableOpacity>
                            ))}
                        </View>

                        {/* Color Selection */}
                        <Text style={[styles.label, dStyles.text, { marginTop: 24, marginBottom: 12 }]}>Color</Text>
                        <View style={styles.grid}>
                            {colorOptions.map((c) => (
                                <TouchableOpacity
                                    key={c}
                                    onPress={() => setColor(c)}
                                    style={[
                                        styles.colorBtn,
                                        { backgroundColor: c },
                                        color === c && { borderWidth: 3, borderColor: 'white' }
                                    ]}
                                />
                            ))}
                            {/* Custom Color Trigger */}
                            <TouchableOpacity
                                style={[styles.colorBtn, { backgroundColor: colors.card, borderWidth: 1, borderColor: colors.border, justifyContent: 'center', alignItems: 'center' }]}
                                onPress={() => setShowColorPicker(true)}
                            >
                                <Plus size={20} color={colors.text} />
                            </TouchableOpacity>
                        </View>

                        {/* Exclude From Total */}
                        <TouchableOpacity
                            style={[styles.excludeBtn, dStyles.card, excludeFromTotal && { borderColor: color }]}
                            onPress={() => setExcludeFromTotal(!excludeFromTotal)}
                        >
                            <View style={{ flex: 1 }}>
                                <Text style={[styles.excludeTitle, dStyles.text]}>Exclude from Total Balance</Text>
                                <Text style={[styles.excludeDesc, dStyles.textSec]}>
                                    Checking this hides this account's money from your main dashboard total.
                                </Text>
                            </View>
                            <View style={[
                                styles.checkbox,
                                excludeFromTotal ? { backgroundColor: color, borderColor: color } : { borderColor: colors.border }
                            ]}>
                                {excludeFromTotal && <Text style={{ color: 'white', fontWeight: 'bold' }}>✓</Text>}
                            </View>
                        </TouchableOpacity>

                        <TouchableOpacity onPress={handleSave} style={[styles.saveBtn, { backgroundColor: colors.primary }]}>
                            <Save size={20} color="black" />
                            <Text style={styles.saveText}>Save Account</Text>
                        </TouchableOpacity>
                        <View style={{ height: 40 }} />
                    </ScrollView>
                </View>

                {/* Color Picker Modal */}
                <Modal visible={showColorPicker} animationType="slide" transparent>
                    <View style={styles.modalOverlay}>
                        <View style={[styles.pickerContainer, { backgroundColor: colors.card, borderColor: colors.border }]}>
                            <View style={styles.pickerHeader}>
                                <Text style={[styles.pickerTitle, { color: colors.text }]}>Pick Custom Color</Text>
                                <TouchableOpacity onPress={() => setShowColorPicker(false)}>
                                    <X size={24} color={colors.textSecondary} />
                                </TouchableOpacity>
                            </View>

                            <ColorPicker
                                style={{ width: '100%', gap: 20, marginBottom: 20 }}
                                value={color}
                                onComplete={(colorObject) => {
                                    'worklet';
                                    runOnJS(setColor)(colorObject.hex);
                                }}
                            >
                                <Preview style={{ marginBottom: 16 }} />
                                <Panel1 style={{ height: 160, marginBottom: 16 }} />
                                <HueSlider style={{ marginBottom: 16 }} />
                                <OpacitySlider />
                            </ColorPicker>

                            <TouchableOpacity
                                style={[styles.pickerSaveButton, { backgroundColor: colors.primary }]}
                                onPress={() => setShowColorPicker(false)}
                            >
                                <Text style={styles.pickerSaveButtonText}>Select Color</Text>
                            </TouchableOpacity>
                        </View>
                    </View>
                </Modal>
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
    inputFn: { borderRadius: 12, paddingHorizontal: 16, height: 56, borderWidth: 1, fontSize: 16 },
    grid: { flexDirection: 'row', flexWrap: 'wrap', gap: 16 },
    iconBtn: { width: 48, height: 48, alignItems: 'center', justifyContent: 'center', borderRadius: 16, borderWidth: 1 },
    colorBtn: { width: 40, height: 40, borderRadius: 20 },
    excludeBtn: { flexDirection: 'row', alignItems: 'center', padding: 16, borderRadius: 12, borderWidth: 1, marginTop: 24, gap: 12 },
    excludeTitle: { fontWeight: 'bold', fontSize: 16, marginBottom: 4 },
    excludeDesc: { fontSize: 12 },
    checkbox: { width: 24, height: 24, borderRadius: 6, borderWidth: 1, alignItems: 'center', justifyContent: 'center' },
    saveBtn: { flexDirection: 'row', alignItems: 'center', justifyContent: 'center', padding: 16, borderRadius: 16, marginTop: 32, gap: 8 },
    saveText: { color: 'black', fontSize: 16, fontWeight: 'bold' },
    modalOverlay: { flex: 1, backgroundColor: 'rgba(0,0,0,0.5)', justifyContent: 'center', padding: 20 },
    pickerContainer: { borderRadius: 16, padding: 20, borderWidth: 1 },
    pickerHeader: { flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center', marginBottom: 20 },
    pickerTitle: { fontSize: 18, fontWeight: '600' },
    pickerSaveButton: { marginTop: 20, padding: 12, borderRadius: 8, alignItems: 'center' },
    pickerSaveButtonText: { color: '#FFF', fontWeight: '600', fontSize: 16 }
});
