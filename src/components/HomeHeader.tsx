import { Bell, Calendar, ChevronLeft, ChevronRight, Divide, Mic, Zap } from 'lucide-react-native';
import React from 'react';
import { Image, Platform, ScrollView, StyleSheet, Text, TouchableOpacity, View } from 'react-native';
import { Colors, useTheme } from '../theme';
import { AppSettings, Category, Debt, NotificationItem, Transaction, TransactionType } from '../types';
import { formatCurrency } from '../utils';
import { CalendarView } from './CalendarView';

interface HomeHeaderProps {
    settings: AppSettings;
    notifications: NotificationItem[];
    balance: number;
    totalIncome: number;
    totalExpense: number;
    isCalendarOpen: boolean;
    setIsCalendarOpen: (v: boolean) => void;
    setShowNotifications: (v: boolean) => void;
    calendarViewDate: Date;
    setCalendarViewDate: (d: Date) => void;
    transactions: Transaction[];
    selectedDate: Date | null;
    setSelectedDate: (d: Date | null) => void;
    handleDayClick: (d: Date) => void;
    onQuickAdd: (type: TransactionType) => void;
    onOpenSplitBill: () => void;
    onOpenSmartInput: () => void;
    categories: Category[];
    debts: Debt[];
    homeFilterDate: Date;
    setHomeFilterDate: (d: Date) => void;
    historyFilter: 'month' | '7days' | '30days' | 'ytd';
    setHistoryFilter: (v: 'month' | '7days' | '30days' | 'ytd') => void;
}

export const HomeHeader = ({
    settings,
    notifications,
    balance,
    totalIncome,
    totalExpense,
    isCalendarOpen,
    setIsCalendarOpen,
    setShowNotifications,
    calendarViewDate,
    setCalendarViewDate,
    transactions,
    selectedDate,
    setSelectedDate,
    handleDayClick,
    onQuickAdd,
    onOpenSplitBill,
    onOpenSmartInput,
    categories,
    debts,
    homeFilterDate,
    setHomeFilterDate,
    historyFilter,
    setHistoryFilter
}: HomeHeaderProps) => {
    const theme = useTheme();
    const colors = Colors[theme];

    const dynamicStyles = {
        text: { color: colors.text },
        textSec: { color: colors.textSecondary },
        card: { backgroundColor: colors.card, borderColor: colors.border },
        iconBtn: { backgroundColor: colors.card },
        notificationBar: { backgroundColor: colors.card, borderBottomColor: colors.border }
    };

    const handlePrevMonth = () => {
        const d = new Date(homeFilterDate);
        d.setMonth(d.getMonth() - 1);
        setHomeFilterDate(d);
    };

    const handleNextMonth = () => {
        const d = new Date(homeFilterDate);
        d.setMonth(d.getMonth() + 1);
        setHomeFilterDate(d);
    };

    const monthNames = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"];
    const monthYearString = `${monthNames[homeFilterDate.getMonth()]} ${homeFilterDate.getFullYear()}`;

    return (
        <View>
            <View style={styles.header}>
                <View style={styles.headerTop}>
                    <View style={{ flexDirection: 'row', alignItems: 'center', gap: 8 }}>
                        <Image source={require('../assets/logo.png')} style={styles.logo} resizeMode="contain" />
                        <Text style={[styles.greeting, dynamicStyles.text]}>My Wallet</Text>
                    </View>
                    <View style={{ flexDirection: 'row', gap: 12 }}>
                        <TouchableOpacity onPress={onOpenSmartInput} style={[styles.bellBtn, dynamicStyles.iconBtn]}>
                            <Mic size={20} color={colors.text} />
                        </TouchableOpacity>
                        <TouchableOpacity onPress={onOpenSplitBill} style={[styles.bellBtn, dynamicStyles.iconBtn]}>
                            <Divide size={20} color={colors.text} />
                        </TouchableOpacity>
                        <TouchableOpacity onPress={() => setIsCalendarOpen(!isCalendarOpen)} style={[styles.bellBtn, dynamicStyles.iconBtn]}>
                            <Calendar size={20} color={isCalendarOpen ? colors.primary : colors.text} />
                        </TouchableOpacity>
                        <TouchableOpacity onPress={() => setShowNotifications(true)} style={[styles.bellBtn, dynamicStyles.iconBtn]}>
                            <Bell size={20} color={colors.text} />
                            {notifications.some(n => !n.isRead) && <View style={[styles.badgeDot, { borderColor: colors.card }]} />}
                        </TouchableOpacity>
                    </View>
                </View>

                <View style={[styles.balanceCard, dynamicStyles.card]}>
                    <View style={styles.balanceHeader}>
                        <View>
                            <Text style={[styles.balanceLabel, dynamicStyles.textSec]}>
                                {selectedDate ? 'Daily Balance' : 'Total Balance'}
                            </Text>
                            <Text style={[styles.balanceAmount, { color: balance >= 0 ? colors.text : colors.danger }]}>
                                {formatCurrency(balance, settings.currency)}
                            </Text>
                        </View>
                        <View style={styles.topRightStatsContainer}>
                            <Text style={[styles.topRightStatLabel, dynamicStyles.textSec]}>This Month:</Text>
                            <Text style={[styles.topRightStatValue, { color: (totalIncome - totalExpense) >= 0 ? colors.text : colors.danger }]}>
                                {formatCurrency(totalIncome - totalExpense, settings.currency)}
                            </Text>
                        </View>
                    </View>
                    <View style={styles.statsRow}>
                        <View style={styles.statCol}>
                            <Text style={[styles.statLabel, dynamicStyles.textSec]}>Income</Text>
                            <Text style={[styles.statVal, dynamicStyles.text]}>{formatCurrency(totalIncome, settings.currency)}</Text>
                        </View>
                        <View style={[styles.divider, { backgroundColor: colors.border }]} />
                        <View style={styles.statCol}>
                            <Text style={[styles.statLabel, dynamicStyles.textSec]}>Expense</Text>
                            <Text style={[styles.statVal, dynamicStyles.text]}>{formatCurrency(totalExpense, settings.currency)}</Text>
                        </View>
                    </View>
                </View>

                <ScrollView horizontal showsHorizontalScrollIndicator={false} contentContainerStyle={styles.filterChipsContainer}>
                    {(['month', '7days', '30days', 'ytd'] as const).map(f => (
                        <TouchableOpacity
                            key={f}
                            style={[
                                styles.filterChip, 
                                historyFilter === f 
                                    ? { backgroundColor: colors.primary, borderColor: colors.primary } 
                                    : { backgroundColor: colors.card, borderColor: colors.border }
                            ]}
                            onPress={() => setHistoryFilter(f)}
                        >
                            <Text style={[styles.filterChipText, { color: historyFilter === f ? '#000' : colors.textSecondary }]}>
                                {f === 'month' ? 'This Month' : f === '7days' ? 'Last 7 Days' : f === '30days' ? 'Last 30 Days' : 'Year to Date'}
                            </Text>
                        </TouchableOpacity>
                    ))}
                </ScrollView>

                {historyFilter === 'month' && (
                    <View style={styles.monthSwitcher}>
                        <TouchableOpacity onPress={handlePrevMonth} style={[styles.monthBtn, dynamicStyles.iconBtn]}>
                            <ChevronLeft size={20} color={colors.text} />
                        </TouchableOpacity>
                        <Text style={[styles.monthText, dynamicStyles.text]}>{monthYearString}</Text>
                        <TouchableOpacity onPress={handleNextMonth} style={[styles.monthBtn, dynamicStyles.iconBtn]}>
                            <ChevronRight size={20} color={colors.text} />
                        </TouchableOpacity>
                    </View>
                )}

            </View>

            {isCalendarOpen && (
                <View style={{ paddingHorizontal: 16 }}>
                    <CalendarView
                        viewDate={calendarViewDate}
                        transactions={transactions}
                        selectedSpecificDate={selectedDate}
                        onDayClick={handleDayClick}
                        onMonthChange={setCalendarViewDate}
                    />
                </View>
            )}

            {selectedDate && (
                <View style={styles.filterBar}>
                    <Text style={[styles.filterText, { color: colors.primary }]}>Filtering: {selectedDate.toDateString()}</Text>
                    <TouchableOpacity onPress={() => setSelectedDate(null)}>
                        <Text style={[styles.clearFilter, dynamicStyles.textSec]}>Clear</Text>
                    </TouchableOpacity>
                </View>
            )}
        </View>
    );
};

const styles = StyleSheet.create({
    header: { padding: 14, paddingTop: Platform.OS === 'android' ? 14 : 14 },
    headerTop: { flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center', marginBottom: 14 },
    logo: { width: 32, height: 32 },
    greeting: { fontSize: 18, fontWeight: 'bold' },
    bellBtn: { width: 40, height: 40, borderRadius: 20, alignItems: 'center', justifyContent: 'center' },
    badgeDot: { position: 'absolute', top: 10, right: 10, width: 8, height: 8, borderRadius: 4, backgroundColor: '#ff6b6b', borderWidth: 1 },
    balanceCard: { borderRadius: 18, padding: 16, borderWidth: 1 },
    monthSwitcher: { flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center', marginTop: 16, paddingHorizontal: 4 },
    monthBtn: { padding: 8, borderRadius: 20 },
    monthText: { fontSize: 14, fontWeight: 'bold' },
    balanceHeader: { flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center', marginBottom: 16 },
    topRightStatsContainer: { flexDirection: 'row', alignItems: 'center', gap: 4 },
    topRightStatLabel: { fontSize: 12, fontWeight: '600' },
    topRightStatValue: { fontSize: 12, fontWeight: 'bold' },
    balanceLabel: { fontSize: 12, textTransform: 'uppercase', fontWeight: '600' },
    balanceAmount: { fontSize: 28, fontWeight: 'bold', marginTop: 2 },
    statsRow: { flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center' },
    statCol: { flex: 1 },
    statLabel: { fontSize: 12, marginBottom: 4 },
    statVal: { fontSize: 16, fontWeight: '600' },
    divider: { width: 1, height: 32, marginHorizontal: 16 },

    filterBar: { flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center', paddingHorizontal: 16, marginBottom: 8 },
    filterText: { fontSize: 12, fontWeight: 'bold' },
    clearFilter: { fontSize: 12 },

    notifSimBar: { padding: 12, borderBottomWidth: 1, paddingTop: Platform.OS === 'android' ? 40 : 12 },
    
    filterChipsContainer: { flexDirection: 'row', gap: 8, paddingVertical: 12, paddingHorizontal: 4 },
    filterChip: { paddingHorizontal: 12, paddingVertical: 6, borderRadius: 16, borderWidth: 1 },
    filterChipText: { fontSize: 12, fontWeight: 'bold' }
});
