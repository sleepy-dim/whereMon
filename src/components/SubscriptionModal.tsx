import { Trash2, X } from 'lucide-react-native';
import React from 'react';
import { Modal, ScrollView, StyleSheet, Text, TouchableOpacity, View } from 'react-native';
import { Colors, useTheme } from '../theme';
import { Category, CurrencyCode, RecurringProfile, TransactionType } from '../types';
import { formatCurrency, parseLocalDate } from '../utils';
import { Icon } from './Icon';

export const SubscriptionModal = ({
    isOpen,
    onClose,
    profiles,
    categories,
    onDelete,
    onEdit,
    currency,
    onAdd
}: {
    isOpen: boolean,
    onClose: () => void,
    profiles: RecurringProfile[],
    categories: Category[],
    onDelete: (id: string) => void,
    onEdit?: (profile: RecurringProfile) => void,
    currency: CurrencyCode,
    onAdd: (type: 'expense' | 'income') => void
}) => {
    const theme = useTheme();
    const colors = Colors[theme];

    const [activeTab, setActiveTab] = React.useState<'expense' | 'income' | 'upcoming'>('expense');

    const filteredProfiles = profiles.filter(p => p.type === activeTab);

    const getDaysUntil = (dateStr: string) => {
        const next = parseLocalDate(dateStr);
        const today = new Date();
        today.setHours(0, 0, 0, 0);
        const diff = next.getTime() - today.getTime();
        const days = Math.ceil(diff / (1000 * 3600 * 24));
        return days;
    };

    const upcomingEvents = React.useMemo(() => {
        if (activeTab !== 'upcoming') return [];
        const upcoming: { id: string, profile: RecurringProfile, date: Date, amount: number, type: TransactionType }[] = [];
        const today = new Date();
        today.setHours(0, 0, 0, 0);
        const limitDate = new Date(today);
        limitDate.setDate(limitDate.getDate() + 30); // Project 30 days

        profiles.forEach(p => {
            let curr = parseLocalDate(p.nextDueDate);
            let iterations = 0;
            // Catch infinite loops just in case
            while (curr <= limitDate && iterations < 100) {
                if (curr >= today) {
                    upcoming.push({ id: p.id + '-' + iterations, profile: p, date: new Date(curr), amount: p.amount, type: p.type });
                }
                
                if (p.frequency === 'daily') curr.setDate(curr.getDate() + 1);
                else if (p.frequency === 'weekly') curr.setDate(curr.getDate() + 7);
                else if (p.frequency === 'monthly') curr.setMonth(curr.getMonth() + 1);
                else if (p.frequency === 'yearly') curr.setFullYear(curr.getFullYear() + 1);
                
                iterations++;
            }
        });

        return upcoming.sort((a, b) => a.date.getTime() - b.date.getTime());
    }, [profiles, activeTab]);

    const total = filteredProfiles.reduce((acc, curr) => {
        let amount = curr.amount;
        if (curr.frequency === 'weekly') amount *= 4;
        if (curr.frequency === 'daily') amount *= 30;
        if (curr.frequency === 'yearly') amount /= 12;
        return acc + amount;
    }, 0);

    return (
        <Modal animationType="slide" transparent={true} visible={isOpen} onRequestClose={onClose}>
            <View style={styles.centeredView}>
                <View style={[styles.modalView, { backgroundColor: colors.background }]}>
                    <View style={[styles.header, { borderBottomColor: colors.border }]}>
                        <TouchableOpacity onPress={onClose} style={[styles.closeBtn, { backgroundColor: colors.border }]}>
                            <X size={20} color={colors.text} />
                        </TouchableOpacity>
                        <Text style={[styles.title, { color: colors.text }]}>Recurring Payments</Text>
                        <TouchableOpacity onPress={() => onAdd(activeTab === 'upcoming' ? 'expense' : activeTab)} style={[styles.addBtn, { backgroundColor: colors.primary }]}>
                            <Text style={styles.addBtnText}>+</Text>
                        </TouchableOpacity>
                    </View>

                    <View style={styles.tabContainer}>
                        <TouchableOpacity onPress={() => setActiveTab('expense')} style={[styles.tab, { backgroundColor: colors.card }, activeTab === 'expense' && [styles.activeTab, { borderColor: colors.primary, backgroundColor: theme === 'dark' ? '#333' : '#e0e0e0' }]]}>
                            <Text style={[styles.tabText, { color: colors.textSecondary }, activeTab === 'expense' && { color: colors.primary }]}>Expenses</Text>
                        </TouchableOpacity>
                        <TouchableOpacity onPress={() => setActiveTab('income')} style={[styles.tab, { backgroundColor: colors.card }, activeTab === 'income' && [styles.activeTab, { borderColor: colors.primary, backgroundColor: theme === 'dark' ? '#333' : '#e0e0e0' }]]}>
                            <Text style={[styles.tabText, { color: colors.textSecondary }, activeTab === 'income' && { color: colors.primary }]}>Income</Text>
                        </TouchableOpacity>
                        <TouchableOpacity onPress={() => setActiveTab('upcoming')} style={[styles.tab, { backgroundColor: colors.card }, activeTab === 'upcoming' && [styles.activeTab, { borderColor: colors.primary, backgroundColor: theme === 'dark' ? '#333' : '#e0e0e0' }]]}>
                            <Text style={[styles.tabText, { color: colors.textSecondary }, activeTab === 'upcoming' && { color: colors.primary }]}>Upcoming</Text>
                        </TouchableOpacity>
                    </View>

                    {activeTab !== 'upcoming' && (
                        <View style={[styles.summaryCard, { backgroundColor: colors.card, borderBottomColor: theme === 'dark' ? '#2a2a2a' : '#d0d0d0' }]}>
                            <Text style={[styles.summaryLabel, { color: colors.textSecondary }]}>Monthly {activeTab === 'expense' ? 'Commitment' : 'Income'}</Text>
                            <Text style={[styles.summaryAmount, { color: activeTab === 'expense' ? colors.danger : colors.success }]}>
                                {formatCurrency(total, currency)}/mo
                            </Text>
                        </View>
                    )}

                    <ScrollView style={styles.body}>
                        {activeTab === 'upcoming' ? (
                            upcomingEvents.length === 0 ? (
                                <View style={styles.emptyState}>
                                    <Text style={[styles.emptyText, { color: colors.text }]}>No upcoming bills.</Text>
                                    <Text style={[styles.emptySub, { color: colors.textSecondary }]}>Your schedule is clear for the next 30 days.</Text>
                                </View>
                            ) : (
                                upcomingEvents.map((evt, idx) => {
                                    const cat = categories.find(c => c.id === evt.profile.categoryId);
                                    const dateStr = evt.date.toLocaleDateString(undefined, { weekday: 'short', month: 'short', day: 'numeric' });
                                    const isFirstOfDate = idx === 0 || upcomingEvents[idx - 1].date.getTime() !== evt.date.getTime();

                                    return (
                                        <View key={evt.id}>
                                            {isFirstOfDate && (
                                                <Text style={[styles.timelineDate, { color: colors.textSecondary, marginTop: idx === 0 ? 0 : 16 }]}>{dateStr}</Text>
                                            )}
                                            <TouchableOpacity 
                                                style={[styles.itemCard, { backgroundColor: colors.card, marginBottom: 8 }]}
                                                onPress={() => onEdit?.(evt.profile)}
                                            >
                                                <View style={[styles.iconBox, { backgroundColor: cat?.color || colors.border }]}>
                                                    <Icon name={cat?.icon || 'MoreHorizontal'} size={20} color="white" />
                                                </View>
                                                <View style={{ flex: 1 }}>
                                                    <Text style={[styles.itemName, { color: colors.text }]}>{evt.profile.note || cat?.name || 'Recurring'}</Text>
                                                    <Text style={[styles.freqText, { color: colors.textSecondary }]}>{evt.profile.frequency}</Text>
                                                </View>
                                                <View style={styles.rightSection}>
                                                    <Text style={[styles.amount, { color: evt.type === 'expense' ? colors.danger : colors.success }]}>
                                                        {evt.type === 'expense' ? '-' : '+'}{formatCurrency(evt.amount, currency)}
                                                    </Text>
                                                </View>
                                            </TouchableOpacity>
                                        </View>
                                    );
                                })
                            )
                        ) : (
                            filteredProfiles.length === 0 ? (
                                <View style={styles.emptyState}>
                                    <Text style={[styles.emptyText, { color: colors.text }]}>No recurring {activeTab}s.</Text>
                                    <Text style={[styles.emptySub, { color: colors.textSecondary }]}>Tap + to add one.</Text>
                                </View>
                            ) : (
                                filteredProfiles.map(sub => {
                                    const cat = categories.find(c => c.id === sub.categoryId);
                                    const days = getDaysUntil(sub.nextDueDate);

                                    return (
                                        <TouchableOpacity 
                                            key={sub.id} 
                                            style={[styles.itemCard, { backgroundColor: colors.card }]}
                                            onPress={() => onEdit?.(sub)}
                                        >
                                            <View style={[styles.iconBox, { backgroundColor: cat?.color || colors.border }]}>
                                                <Icon name={cat?.icon || 'MoreHorizontal'} size={20} color="white" />
                                            </View>
                                            <View style={{ flex: 1 }}>
                                                <Text style={[styles.itemName, { color: colors.text }]}>{sub.note || cat?.name || 'Recurring'}</Text>
                                                <View style={[styles.freqBadge, { backgroundColor: colors.border }]}>
                                                    <Text style={[styles.freqText, { color: colors.textSecondary }]}>{sub.frequency}</Text>
                                                </View>
                                            </View>
                                            <View style={styles.rightSection}>
                                                <Text style={[styles.amount, { color: activeTab === 'expense' ? colors.danger : colors.success }]}>
                                                    {activeTab === 'expense' ? '-' : '+'}{formatCurrency(sub.amount, currency)}
                                                </Text>
                                                <Text style={[styles.dueText, { color: colors.textSecondary }, days <= 3 ? [styles.dueSoon, { color: colors.danger }] : null]}>
                                                    {days === 0 ? 'Due Today' : days < 0 ? 'Overdue' : `in ${days} days`}
                                                </Text>
                                            </View>
                                            <TouchableOpacity onPress={(e) => { e.stopPropagation(); onDelete(sub.id); }} style={[styles.deleteBtn, { backgroundColor: theme === 'dark' ? '#ff6b6b10' : '#ffebeb' }]}>
                                                <Trash2 size={16} color={colors.danger} />
                                            </TouchableOpacity>
                                        </TouchableOpacity>
                                    );
                                })
                            )
                        )}
                        <View style={{ height: 40 }} />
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
    addBtn: { width: 40, height: 40, borderRadius: 20, alignItems: 'center', justifyContent: 'center' },
    addBtnText: { fontSize: 24, fontWeight: 'bold', color: 'black' },

    tabContainer: { flexDirection: 'row', padding: 16, gap: 12 },
    tab: { flex: 1, paddingVertical: 10, alignItems: 'center', borderRadius: 8 },
    activeTab: { borderWidth: 1 },
    tabText: { fontWeight: 'bold' },

    summaryCard: { marginHorizontal: 20, marginBottom: 20, padding: 20, borderRadius: 16, alignItems: 'center', borderBottomWidth: 4 },
    summaryLabel: { textTransform: 'uppercase', fontSize: 12, fontWeight: 'bold' },
    summaryAmount: { fontSize: 32, fontWeight: 'bold', marginVertical: 8 },
    summaryDesc: { fontSize: 12 },

    body: { paddingHorizontal: 20 },

    itemCard: { flexDirection: 'row', alignItems: 'center', padding: 16, borderRadius: 12, marginBottom: 12, gap: 12 },
    iconBox: { width: 40, height: 40, borderRadius: 12, alignItems: 'center', justifyContent: 'center' },
    itemName: { fontWeight: 'bold', fontSize: 16, marginBottom: 4 },
    freqBadge: { alignSelf: 'flex-start', paddingHorizontal: 6, paddingVertical: 2, borderRadius: 4 },
    freqText: { fontSize: 10, textTransform: 'capitalize' },

    rightSection: { alignItems: 'flex-end', marginRight: 8 },
    amount: { fontWeight: 'bold', fontSize: 16 },
    dueText: { fontSize: 10, marginTop: 4 },
    dueSoon: { fontWeight: 'bold' },

    deleteBtn: { padding: 8, borderRadius: 8 },

    emptyState: { alignItems: 'center', marginTop: 40 },
    emptyText: { fontSize: 18, fontWeight: 'bold' },
    emptySub: { marginTop: 8, textAlign: 'center', width: '70%' },
    
    timelineDate: { fontSize: 13, fontWeight: 'bold', textTransform: 'uppercase', marginBottom: 8, marginLeft: 4 }
});
