import { BookOpen, ChevronDown, ChevronUp, Mail, Play, X } from 'lucide-react-native';
import React, { useState } from 'react';
import { Linking, Modal, ScrollView, StyleSheet, Text, TouchableOpacity, View } from 'react-native';
import { Colors, useTheme } from '../theme';

interface HelpTopic {
    id: string;
    title: string;
    content: string;
}

const HELP_TOPICS: HelpTopic[] = [
    {
        id: 'getting-started',
        title: 'Getting Started',
        content: 'Welcome to the app! You can track your daily expenses and income. Tap the "+" button on the Home screen or use the Quick Add shortcuts above it to log a new transaction.'
    },
    {
        id: 'accounts-wallets',
        title: 'Accounts & Wallets',
        content: 'You can manage separate balances across various accounts (like Cash, Bank, Credit Card). Enable this in Settings > Capabilities. When adding a transaction, you can then select its associated account or perform a "Transfer" between accounts.'
    },
    {
        id: 'smart-tags',
        title: 'Smart Tags & Filtering',
        content: 'Include hashtags (e.g., #Vacation) in your transaction notes. On the Home screen, a list of your tags will automatically appear below your balance, allowing you to instantly filter your records.'
    },
    {
        id: 'heat-map',
        title: 'Interactive Heat-Map',
        content: 'Tap the calendar icon on the Home screen to see the Heat-Map Calendar. Days are color-coded based on the intensity of your spending (red) or income (green). Tap any day to see its detailed transactions.'
    },
    {
        id: 'receipt-ocr',
        title: 'Receipt Scanning (OCR)',
        content: 'When adding an Expense, you can tap the Camera icon next to the amount input to snap a picture of your receipt. The app will attempt to extract the amount automatically.'
    },
    {
        id: 'bill-split',
        title: 'Bill-Splitting & Debt',
        content: 'Tap the "Divide" icon on the Home screen to split a bill. When saving a person\'s share, toggle "Add to Debt Tracker" to automatically track who owes you money in the Me tab.'
    },
    {
        id: 'budgets-alerts',
        title: 'Budgets & Smart Alerts',
        content: 'Set monthly limits in the Categories tab. The app will send you push notifications when your spending approaches the thresholds defined in your Settings (e.g., 50%, 75%, 90% of your budget).'
    },
    {
        id: 'health-score',
        title: 'Financial Health Score',
        content: 'The widget on the Home screen grades your financial habits based on your savings rate, budget adherence, and debt ratio.'
    }
];

export const HelpModal = ({
    isOpen,
    onClose,
    onOpenTutorial
}: {
    isOpen: boolean,
    onClose: () => void,
    onOpenTutorial: () => void
}) => {
    const theme = useTheme();
    const colors = Colors[theme];
    const [expandedTopicId, setExpandedTopicId] = useState<string | null>(null);

    const toggleTopic = (id: string) => {
        if (expandedTopicId === id) {
            setExpandedTopicId(null);
        } else {
            setExpandedTopicId(id);
        }
    };

    const handleContactSupport = () => {
        // We leave this as a placeholder or generic mailto link as requested by the user
        const email = 'support@example.com';
        const subject = 'Where Money Support Request';
        Linking.openURL(`mailto:${email}?subject=${encodeURIComponent(subject)}`).catch(err => {
            console.error('Failed to open mail client', err);
            alert('Unable to open your email client. You can reach us at ' + email);
        });
    };

    if (!isOpen) return null;

    // Dynamic Styles based on theme
    const dStyles = {
        background: { backgroundColor: colors.background },
        card: { backgroundColor: colors.card, borderColor: colors.border },
        text: { color: colors.text },
        textSec: { color: colors.textSecondary },
        headerBorder: { borderBottomColor: colors.border },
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
                        <Text style={[styles.title, dStyles.text]}>Help & Support</Text>
                        <View style={{ width: 40 }} />
                    </View>

                    <ScrollView style={styles.body} contentContainerStyle={{ paddingBottom: 40 }}>
                        <View style={styles.section}>
                            <View style={styles.sectionHeader}>
                                <BookOpen size={18} color={colors.primary} />
                                <Text style={[styles.sectionTitle, dStyles.text]}>App Tutorial & Features</Text>
                            </View>

                            {HELP_TOPICS.map((topic) => {
                                const isExpanded = expandedTopicId === topic.id;
                                return (
                                    <View key={topic.id} style={[styles.topicContainer, dStyles.card]}>
                                        <TouchableOpacity
                                            style={styles.topicHeader}
                                            onPress={() => toggleTopic(topic.id)}
                                            activeOpacity={0.7}
                                        >
                                            <Text style={[styles.topicTitle, dStyles.text]}>{topic.title}</Text>
                                            {isExpanded ? (
                                                <ChevronUp size={20} color={colors.textSecondary} />
                                            ) : (
                                                <ChevronDown size={20} color={colors.textSecondary} />
                                            )}
                                        </TouchableOpacity>

                                        {isExpanded && (
                                            <View style={styles.topicContent}>
                                                <Text style={[styles.topicText, dStyles.textSec]}>{topic.content}</Text>
                                            </View>
                                        )}
                                    </View>
                                );
                            })}
                        </View>

                        <View style={styles.section}>
                            <View style={styles.sectionHeader}>
                                <Mail size={18} color={colors.primary} />
                                <Text style={[styles.sectionTitle, dStyles.text]}>Contact Us</Text>
                            </View>

                            <TouchableOpacity
                                style={[styles.contactBtn, { backgroundColor: colors.primary, marginBottom: 12 }]}
                                onPress={() => {
                                    onClose();
                                    onOpenTutorial();
                                }}
                            >
                                <Play size={18} color="black" />
                                <Text style={styles.contactBtnText}>Re-watch App Tutorial</Text>
                            </TouchableOpacity>

                            <TouchableOpacity
                                style={[styles.contactBtn, { backgroundColor: colors.border }]}
                                onPress={handleContactSupport}
                            >
                                <Mail size={18} color={colors.text} />
                                <Text style={[styles.contactBtnText, { color: colors.text }]}>Email Support</Text>
                            </TouchableOpacity>
                        </View>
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
    section: { marginBottom: 32 },
    sectionHeader: { flexDirection: 'row', alignItems: 'center', gap: 8, marginBottom: 16 },
    sectionTitle: { fontSize: 16, fontWeight: 'bold', textTransform: 'uppercase' },

    // Topics
    topicContainer: { borderRadius: 12, borderWidth: 1, marginBottom: 8, overflow: 'hidden' },
    topicHeader: { flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center', padding: 16 },
    topicTitle: { fontSize: 16, fontWeight: '600' },
    topicContent: { padding: 16, paddingTop: 0 },
    topicText: { fontSize: 14, lineHeight: 20 },

    // Contact
    contactDesc: { fontSize: 14, marginBottom: 16, lineHeight: 20 },
    contactBtn: { flexDirection: 'row', alignItems: 'center', justifyContent: 'center', gap: 8, padding: 16, borderRadius: 12 },
    contactBtnText: { color: 'black', fontWeight: 'bold', fontSize: 16 }
});
