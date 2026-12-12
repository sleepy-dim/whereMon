import { ArrowDownCircle, ArrowUpCircle, Bell, DollarSign, Download, Moon, ShieldAlert, Sun, Trash2, X, Zap } from 'lucide-react-native';
import React from 'react';
import { Alert, Modal, ScrollView, StyleSheet, Switch, Text, TextInput, TouchableOpacity, View } from 'react-native';
import { Colors, useTheme } from '../theme';
import { AppSettings, Category, CurrencyCode, TransactionType } from '../types';
import { Icon } from './Icon';

export const SettingsModal = ({
    isOpen,
    onClose,
    settings,
    onUpdateSettings,
    onClearData,
    onSendShortcut,
    onSendPreset,
    onExportCSV,
    onExportPDF,
    onOpenHelp,
    categories
}: {
    isOpen: boolean,
    onClose: () => void,
    settings: AppSettings,
    onUpdateSettings: (newSettings: AppSettings) => void,
    onClearData: () => void,
    onSendShortcut: (type: TransactionType) => void,
    onSendPreset: (amount: number, type: TransactionType) => void,
    onExportCSV: () => void,
    onExportPDF: () => void,
    onOpenHelp: () => void,
    categories: Category[]
}) => {
    const theme = useTheme();
    const colors = Colors[theme];

    // Local state for text inputs to prevent cursor jumping/deleting while typing
    const [shortcutsText, setShortcutsText] = React.useState(settings.widgetShortcuts ? settings.widgetShortcuts.join(',') : '10,50,100');
    const [thresholdsText, setThresholdsText] = React.useState(settings.budgetAlertThresholds ? settings.budgetAlertThresholds.join(',') : '50,75,90');

    // Update local state if settings change externally, but avoid overwriting while typing trailing commas
    React.useEffect(() => {
        const parsedLocal = shortcutsText.split(',').map(s => parseFloat(s.trim())).filter(n => !isNaN(n));
        const settingsShortcuts = settings.widgetShortcuts || [10, 50, 100];
        if (JSON.stringify(parsedLocal) !== JSON.stringify(settingsShortcuts)) {
            setShortcutsText(settingsShortcuts.join(','));
        }
    }, [settings.widgetShortcuts]);

    React.useEffect(() => {
        const parsedLocal = thresholdsText.split(',').map(s => parseFloat(s.trim())).filter(n => !isNaN(n));
        const settingsThresholds = settings.budgetAlertThresholds || [50, 75, 90];
        if (JSON.stringify(parsedLocal) !== JSON.stringify(settingsThresholds)) {
            setThresholdsText(settingsThresholds.join(','));
        }
    }, [settings.budgetAlertThresholds]);

    const toggleNotification = (val: boolean) => {
        onUpdateSettings({ ...settings, enableQuickAddNotification: val });
    };

    const toggleTheme = (val: boolean) => {
        onUpdateSettings({ ...settings, theme: val ? 'dark' : 'light' });
    };

    const changeCurrency = (curr: CurrencyCode) => {
        onUpdateSettings({ ...settings, currency: curr });
    };

    const handleClearData = () => {
        Alert.alert(
            "Clear All Data",
            "Are you sure? This will delete all transactions, categories, and settings. This action cannot be undone.",
            [
                { text: "Cancel", style: "cancel" },
                { text: "Delete", style: "destructive", onPress: onClearData }
            ]
        );
    };

    return (
        <Modal animationType="slide" transparent={true} visible={isOpen} onRequestClose={onClose}>
            <View style={styles.centeredView}>
                <View style={[styles.modalView, { backgroundColor: colors.background }]}>
                    <View style={[styles.header, { borderBottomColor: colors.border }]}>
                        <TouchableOpacity onPress={onClose} style={[styles.closeBtn, { backgroundColor: colors.border }]}>
                            <X size={20} color={colors.text} />
                        </TouchableOpacity>
                        <Text style={[styles.title, { color: colors.text }]}>Settings</Text>
                        <View style={{ width: 40 }} />
                    </View>

                    <ScrollView style={styles.body}>

                        {/* Appearance Section */}
                        <View style={styles.section}>
                            <View style={styles.sectionHeader}>
                                {theme === 'dark' ? <Moon size={18} color={colors.primary} /> : <Sun size={18} color={colors.primary} />}
                                <Text style={[styles.sectionTitle, { color: colors.text }]}>Appearance</Text>
                            </View>
                            <View style={[styles.settingRow, { marginBottom: 0 }]}>
                                <View style={{ flex: 1 }}>
                                    <Text style={[styles.settingLabel, { color: colors.text }]}>Dark Mode</Text>
                                    <Text style={[styles.settingDesc, { color: colors.textSecondary }]}>Switch between dark and light themes.</Text>
                                </View>
                                <Switch
                                    value={theme === 'dark'}
                                    onValueChange={toggleTheme}
                                    trackColor={{ false: '#767577', true: colors.primary }}
                                    thumbColor={'white'}
                                />
                            </View>
                        </View>

                        {/* Currency Section */}
                        <View style={styles.section}>
                            <View style={styles.sectionHeader}>
                                <DollarSign size={18} color={colors.primary} />
                                <Text style={[styles.sectionTitle, { color: colors.text }]}>Currency</Text>
                            </View>
                            <View style={styles.currencyGrid}>
                                {(['USD', 'EUR', 'GBP', 'JPY', 'INR', 'PKR', 'SAR', 'AED', 'CAD', 'AUD'] as CurrencyCode[]).map(curr => (
                                    <TouchableOpacity
                                        key={curr}
                                        onPress={() => changeCurrency(curr)}
                                        style={[styles.currBtn, { backgroundColor: colors.card, borderColor: colors.border }, settings.currency === curr && { backgroundColor: colors.primary, borderColor: colors.primary }]}
                                    >
                                        <Text style={[styles.currText, { color: colors.textSecondary }, settings.currency === curr && { color: 'black' }]}>{curr}</Text>
                                    </TouchableOpacity>
                                ))}
                            </View>
                        </View>

                        {/* Feature Toggles */}
                        <View style={styles.section}>
                            <View style={styles.sectionHeader}>
                                <Zap size={18} color={colors.primary} />
                                <Text style={[styles.sectionTitle, { color: colors.text }]}>Capabilities</Text>
                            </View>

                            {/* Wallets Setup */}
                            <View style={styles.settingRow}>
                                <View style={{ flex: 1 }}>
                                    <Text style={[styles.settingLabel, { color: colors.text }]}>Accounts & Wallets</Text>
                                    <Text style={[styles.settingDesc, { color: colors.textSecondary }]}>Enable multi-wallet tracking and transfers.</Text>
                                </View>
                                <Switch
                                    value={settings.enableWallets || false}
                                    onValueChange={(val) => onUpdateSettings({ ...settings, enableWallets: val })}
                                    trackColor={{ false: '#767577', true: colors.primary }}
                                    thumbColor={'white'}
                                />
                            </View>

                            {/* Budget Alerts Setup */}
                            <View style={styles.settingRow}>
                                <View style={{ flex: 1, paddingRight: 16 }}>
                                    <Text style={[styles.settingLabel, { color: colors.text }]}>Budget Alerts (%)</Text>
                                    <Text style={[styles.settingDesc, { color: colors.textSecondary }]}>e.g., 50,75,90 (Comma separated)</Text>
                                </View>
                                <TextInput
                                    style={[styles.input, { color: colors.text, width: 120, borderBottomColor: colors.border }]}
                                    value={thresholdsText}
                                    onChangeText={(text) => {
                                        setThresholdsText(text);
                                        const arr = text.split(',').map(s => parseInt(s.trim())).filter(n => !isNaN(n));
                                        if (arr.length > 0) {
                                            onUpdateSettings({ ...settings, budgetAlertThresholds: arr });
                                        }
                                    }}
                                    onBlur={() => {
                                        const arr = thresholdsText.split(',').map(s => parseInt(s.trim())).filter(n => !isNaN(n));
                                        onUpdateSettings({ ...settings, budgetAlertThresholds: arr });
                                        setThresholdsText(arr.join(','));
                                    }}
                                    keyboardType="numbers-and-punctuation"
                                    placeholder="50,75,90"
                                />
                            </View>


                            {/* Default Expense Category */}
                            <Text style={[styles.subHeader, { color: colors.textSecondary, marginTop: 16, marginBottom: 12 }]}>Widget Default Category</Text>
                            <ScrollView 
                                horizontal 
                                showsHorizontalScrollIndicator={false} 
                                contentContainerStyle={styles.catScrollContentSettings}
                                style={{ marginBottom: 20 }}
                            >
                                {categories.filter(c => c.type === 'expense' && c.enabled).map(cat => (
                                    <TouchableOpacity
                                        key={cat.id}
                                        onPress={() => onUpdateSettings({ ...settings, defaultExpenseCategoryId: cat.id })}
                                        style={[
                                            styles.catItemSettingsHorizontal,
                                            { backgroundColor: colors.card, borderColor: colors.border },
                                            settings.defaultExpenseCategoryId === cat.id && { borderColor: cat.color, borderWidth: 2, backgroundColor: cat.color + '10' }
                                        ]}
                                    >
                                        <Icon name={cat.icon} size={20} color={cat.color} />
                                        <Text numberOfLines={1} style={[styles.catGridLabel, { color: colors.textSecondary }, settings.defaultExpenseCategoryId === cat.id && { color: colors.text, fontWeight: 'bold' }]}>
                                            {cat.name}
                                        </Text>
                                    </TouchableOpacity>
                                ))}
                            </ScrollView>

                            {/* Widget Shortcuts Config */}
                            <Text style={[styles.subHeader, { color: colors.textSecondary, marginTop: 16, marginBottom: 12 }]}>Home Widget Shortcuts</Text>
                            <View style={[styles.settingRow, { marginBottom: 12 }]}>
                                <View style={{ flex: 1, paddingRight: 16 }}>
                                    <Text style={[styles.settingLabel, { color: colors.text }]}>Shortcut Amounts</Text>
                                    <Text style={[styles.settingDesc, { color: colors.textSecondary }]}>Three comma-separated values (e.g., 10,50,100)</Text>
                                </View>
                                <TextInput
                                    style={[styles.input, { color: colors.text, width: 120, borderBottomColor: colors.border }]}
                                    value={shortcutsText}
                                    onChangeText={(text) => {
                                        setShortcutsText(text);
                                        const arr = text.split(',').map(s => parseFloat(s.trim())).filter(n => !isNaN(n)).slice(0, 3);
                                        if (arr.length > 0) {
                                            onUpdateSettings({ ...settings, widgetShortcuts: arr });
                                        }
                                    }}
                                    onBlur={() => {
                                        const arr = shortcutsText.split(',').map(s => parseFloat(s.trim())).filter(n => !isNaN(n)).slice(0, 3);
                                        onUpdateSettings({ ...settings, widgetShortcuts: arr });
                                        setShortcutsText(arr.join(','));
                                    }}
                                    keyboardType="numbers-and-punctuation"
                                    placeholder="10,50,100"
                                />
                            </View>
                        </View>

                        {/* Shortcuts Section */}
                        <View style={styles.section}>
                            <View style={styles.sectionHeader}>
                                <Bell size={18} color={colors.success} />
                                <Text style={[styles.sectionTitle, { color: colors.text }]}>System Shortcuts</Text>
                            </View>

                            <View style={styles.shortcutGrid}>
                                <TouchableOpacity style={[styles.shortcutBtn, { backgroundColor: colors.card, borderColor: colors.border }]} onPress={() => onSendShortcut('expense')}>
                                    <View style={[styles.shortcutIcon, { backgroundColor: colors.danger }]}>
                                        <ArrowDownCircle size={20} color="white" />
                                    </View>
                                    <View style={{ flex: 1 }}>
                                        <Text style={[styles.shortcutTitle, { color: colors.text }]}>Add Expense</Text>
                                        <Text style={[styles.shortcutDesc, { color: colors.textSecondary }]}>Notification to open modal</Text>
                                    </View>
                                </TouchableOpacity>

                                <TouchableOpacity style={[styles.shortcutBtn, { backgroundColor: colors.card, borderColor: colors.border }]} onPress={() => onSendShortcut('income')}>
                                    <View style={[styles.shortcutIcon, { backgroundColor: colors.success }]}>
                                        <ArrowUpCircle size={20} color="white" />
                                    </View>
                                    <View style={{ flex: 1 }}>
                                        <Text style={[styles.shortcutTitle, { color: colors.text }]}>Add Income</Text>
                                        <Text style={[styles.shortcutDesc, { color: colors.textSecondary }]}>Notification to open modal</Text>
                                    </View>
                                </TouchableOpacity>
                            </View>

                        </View>

                        {/* In-App & Notifications */}
                        <View style={styles.section}>
                            <View style={styles.sectionHeader}>
                                <Zap size={18} color={colors.textSecondary} />
                                <Text style={[styles.sectionTitle, { color: colors.text }]}>Display & Notifications</Text>
                            </View>

                            {/* Dashboard Quick Bar */}
                            <View style={styles.settingRow}>
                                <View style={{ flex: 1 }}>
                                    <Text style={[styles.settingLabel, { color: colors.text }]}>Dashboard Quick Bar</Text>
                                    <Text style={[styles.settingDesc, { color: colors.textSecondary }]}>Show toolbar on home screen.</Text>
                                </View>
                                <Switch
                                    value={settings.enableQuickAddNotification}
                                    onValueChange={toggleNotification}
                                    trackColor={{ false: '#767577', true: colors.primary }}
                                    thumbColor={'white'}
                                />
                            </View>

                            {/* Search Bar Toggle */}
                            <View style={styles.settingRow}>
                                <View style={{ flex: 1 }}>
                                    <Text style={[styles.settingLabel, { color: colors.text }]}>Search Bar</Text>
                                    <Text style={[styles.settingDesc, { color: colors.textSecondary }]}>Show/hide the search bar on home screen.</Text>
                                </View>
                                <Switch
                                    value={settings.showSearchBar}
                                    onValueChange={(val) => onUpdateSettings({ ...settings, showSearchBar: val })}
                                    trackColor={{ false: '#767577', true: colors.primary }}
                                    thumbColor={'white'}
                                />
                            </View>

                            {/* Persistent Notification */}
                            <View style={styles.settingRow}>
                                <View style={{ flex: 1 }}>
                                    <Text style={[styles.settingLabel, { color: colors.text }]}>Persistent Notification</Text>
                                    <Text style={[styles.settingDesc, { color: colors.textSecondary }]}>Keep a shortcut in notification center.</Text>
                                </View>
                                <Switch
                                    value={settings.enablePersistentNotification}
                                    onValueChange={(val) => onUpdateSettings({ ...settings, enablePersistentNotification: val })}
                                    trackColor={{ false: '#767577', true: colors.primary }}
                                    thumbColor={'white'}
                                />
                            </View>

                            {/* Confirmation Alerts */}
                            <View style={styles.settingRow}>
                                <View style={{ flex: 1 }}>
                                    <Text style={[styles.settingLabel, { color: colors.text }]}>Confirmation Alerts</Text>
                                    <Text style={[styles.settingDesc, { color: colors.textSecondary }]}>Show "Saved!" notifications after adding.</Text>
                                </View>
                                <Switch
                                    value={settings.enableSystemNotifications}
                                    onValueChange={(val) => onUpdateSettings({ ...settings, enableSystemNotifications: val })}
                                    trackColor={{ false: '#767577', true: colors.primary }}
                                    thumbColor={'white'}
                                />
                            </View>
                        </View>

                        {/* Data Section */}
                        <View style={styles.section}>
                            <View style={styles.sectionHeader}>
                                <ShieldAlert size={18} color={colors.danger} />
                                <Text style={[styles.sectionTitle, { color: colors.text }]}>Data Management</Text>
                            </View>
                            <TouchableOpacity onPress={onExportCSV} style={[styles.dangerBtn, { backgroundColor: colors.success, marginBottom: 12 }]}>
                                <Download size={18} color="white" />
                                <Text style={styles.dangerText}>Export CSV</Text>
                            </TouchableOpacity>

                            <TouchableOpacity onPress={onExportPDF} style={[styles.dangerBtn, { backgroundColor: colors.primary, marginBottom: 16 }]}>
                                <Download size={18} color="white" />
                                <Text style={styles.dangerText}>Export PDF Report</Text>
                            </TouchableOpacity>

                            <TouchableOpacity onPress={handleClearData} style={styles.dangerBtn}>
                                <Trash2 size={18} color="white" />
                                <Text style={styles.dangerText}>Reset All Data</Text>
                            </TouchableOpacity>
                        </View>

                        {/* Help & Support Section */}
                        <View style={styles.section}>
                            <View style={styles.sectionHeader}>
                                {/* Using Bell as a fallback icon for now, or just let users tap the button */}
                                <Text style={[styles.sectionTitle, { color: colors.text }]}>Help & Support</Text>
                            </View>

                            <TouchableOpacity onPress={onOpenHelp} style={[styles.dangerBtn, { backgroundColor: colors.primary, marginBottom: 16 }]}>
                                <Text style={[styles.dangerText, { color: 'black' }]}>Open Help Center</Text>
                            </TouchableOpacity>
                        </View>

                    </ScrollView>
                </View>
            </View >
        </Modal >
    );
};

const styles = StyleSheet.create({
    centeredView: { flex: 1, justifyContent: 'flex-end', backgroundColor: '#000000cc' },
    modalView: { borderTopLeftRadius: 24, borderTopRightRadius: 24, height: '80%', width: '100%' },
    header: { flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center', padding: 16, borderBottomWidth: 1 },
    closeBtn: { padding: 8, borderRadius: 20 },
    title: { fontSize: 18, fontWeight: 'bold' },
    body: { padding: 20 },
    section: { marginBottom: 32 },
    sectionHeader: { flexDirection: 'row', alignItems: 'center', gap: 8, marginBottom: 16 },
    sectionTitle: { fontSize: 16, fontWeight: 'bold', textTransform: 'uppercase' },
    subHeader: { fontSize: 12, fontWeight: 'bold', marginBottom: 8, textTransform: 'uppercase' },
    currencyGrid: { flexDirection: 'row', flexWrap: 'wrap', gap: 12 },
    currBtn: { paddingVertical: 10, paddingHorizontal: 16, borderRadius: 8, borderWidth: 1 },
    currText: { fontWeight: 'bold' },
    input: { padding: 8, borderBottomWidth: 1, fontSize: 16, textAlign: 'center' },
    settingRow: { flexDirection: 'row', alignItems: 'center', justifyContent: 'space-between', marginBottom: 20 },
    settingLabel: { fontSize: 16, fontWeight: '500', marginBottom: 4 },
    settingDesc: { fontSize: 12, paddingRight: 16 },
    dangerBtn: { flexDirection: 'row', alignItems: 'center', justifyContent: 'center', gap: 8, backgroundColor: '#ff6b6b', padding: 16, borderRadius: 12 },
    dangerText: { color: 'white', fontWeight: 'bold' },
    shortcutGrid: { gap: 12 },
    shortcutBtn: { flexDirection: 'row', alignItems: 'center', padding: 12, borderRadius: 12, gap: 12 },
    shortcutIcon: { width: 36, height: 36, borderRadius: 18, alignItems: 'center', justifyContent: 'center' },
    shortcutTitle: { fontWeight: 'bold', fontSize: 14 },
    shortcutDesc: { fontSize: 10, marginTop: 2 },
    catMiniBtn: { width: 44, height: 44, borderRadius: 22, alignItems: 'center', justifyContent: 'center', borderWidth: 1 },
    catGridRedesign: { flexDirection: 'row', flexWrap: 'wrap', gap: 10, marginBottom: 20 },
    catGridItem: { width: '23%', paddingVertical: 12, alignItems: 'center', justifyContent: 'center', borderRadius: 12, borderWidth: 1 },
    catGridLabel: { fontSize: 10, textAlign: 'center' },
    catScrollContentSettings: { gap: 10, paddingRight: 20 },
    catItemSettingsHorizontal: { width: 70, height: 70, borderRadius: 35, alignItems: 'center', justifyContent: 'center', borderWidth: 1, gap: 4 }
});
