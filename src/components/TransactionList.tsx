
import { Hash, Paperclip, Pencil, Trash2, Wallet as WalletIcon } from 'lucide-react-native';
import React, { useMemo, useState } from 'react';
import { ScrollView, SectionList, StyleSheet, Text, TouchableOpacity, View } from 'react-native';
import { Swipeable } from 'react-native-gesture-handler';
import { Colors, useTheme } from '../theme';
import { Category, DailyGroup, Transaction, Wallet } from '../types';
import { Icon } from './Icon';
import { stringToColor } from '../utils';

// TransactionItem - Rendered for every transaction
export const TransactionItem = ({ t, category, wallets, onView, onEdit, onDelete }: {
    t: Transaction,
    category: Category | undefined,
    wallets?: Wallet[],
    categories: Category[],
    onView: (t: Transaction) => void,
    onEdit: (t: Transaction) => void,
    onDelete: (id: string) => void
}) => {
    const theme = useTheme();
    const colors = Colors[theme];
    const isOther = category?.id === 'other';
    
    let displayName = category?.name || 'Unknown';
    let iconName = category?.icon || 'MoreHorizontal';
    let iconBgColor = category?.color || colors.textSecondary;

    if (t.categoryId === 'system_goal_deposit') {
        displayName = 'Savings Set Aside';
        iconName = 'TrendingUp';
        iconBgColor = '#4ecdc4';
    } else if (t.categoryId === 'system_debt_balance') {
        displayName = t.type === 'income' ? 'Debt Recovered' : 'Debt Repayment';
        iconName = 'CreditCard';
        iconBgColor = t.type === 'income' ? colors.success : colors.danger;
    } else if (t.type === 'transfer') {
        const fromWallet = wallets?.find(w => w.id === t.walletId)?.name || 'Wallet';
        const toWallet = wallets?.find(w => w.id === t.transferWalletId)?.name || 'Wallet';
        displayName = `Transfer from ${fromWallet} to ${toWallet}`;
        iconBgColor = colors.primary;
        iconName = 'ArrowRightLeft';
    } else if (isOther && t.note) {
        displayName = t.note;
        iconBgColor = stringToColor(t.note.trim().toLowerCase(), category?.color || '#6b7280', categories);
    }

    const displayNote = (isOther || t.type === 'transfer') ? '' : t.note;

    const renderRightActions = (progress: any, dragX: any) => {
        return (
            <View style={styles.rightActionContainer}>
                <TouchableOpacity onPress={() => onEdit(t)} style={[styles.rightAction, { backgroundColor: '#FF9F43' }]}>
                    <Pencil size={20} color="white" />
                </TouchableOpacity>
                <TouchableOpacity onPress={() => onDelete(t.id)} style={[styles.rightAction, { backgroundColor: '#FF6B6B' }]}>
                    <Trash2 size={20} color="white" />
                </TouchableOpacity>
            </View>
        );
    };

    return (
        <Swipeable renderRightActions={renderRightActions} overshootRight={false}>
            <TouchableOpacity
                style={[styles.itemContainer, { backgroundColor: colors.card, borderBottomColor: colors.border }]}
                onPress={() => onView(t)}
                activeOpacity={0.7}
            >
                <View style={styles.leftSection}>
                    <View style={[styles.iconBox, { backgroundColor: iconBgColor }]}>
                        <Icon name={iconName} size={16} />
                    </View>
                    <View>
                        <View style={styles.row}>
                            <Text style={[styles.catName, { color: colors.text }]}>{displayName}</Text>
                            {t.recurringId && <View style={styles.badge}><Text style={styles.badgeText}>R</Text></View>}
                            {t.receiptUri && <Paperclip size={12} color={colors.textSecondary} />}
                        </View>
                        {displayNote ? <Text style={[styles.note, { color: colors.textSecondary }]}>{displayNote}</Text> : null}
                        {isOther && <Text style={[styles.note, { color: colors.textSecondary }]}>Custom Item</Text>}
                    </View>
                </View>
                <View style={styles.rightSection}>
                    <Text style={[styles.amount, { color: t.type === 'income' ? colors.success : colors.danger }]}>
                        {t.type === 'income' ? '+' : '-'}{t.amount}
                    </Text>
                </View>
            </TouchableOpacity>
        </Swipeable>
    );
};

// SectionHeader - Rendered once per date group
const SectionHeader = ({ section }: { section: DailyGroup }) => {
    const theme = useTheme();
    const colors = Colors[theme];
    return (
        <View style={[styles.groupHeader, { backgroundColor: colors.card, borderBottomColor: colors.border }]}>
            <View style={styles.row}>
                <Text style={[styles.dateNum, { color: colors.textSecondary }]}>{new Date(section.date).getDate()}</Text>
                <View style={[styles.dayTag, { backgroundColor: theme === 'dark' ? '#ffffff10' : '#00000010' }]}>
                    <Text style={[styles.dayText, { color: colors.textSecondary }]}>{new Date(section.date).toLocaleDateString(undefined, { weekday: 'short' })}</Text>
                </View>
            </View>
            <View style={styles.row}>
                {section.totalIncome > 0 && <Text style={[styles.incomeText, { color: colors.success }]}>+{section.totalIncome}</Text>}
                {section.totalExpense > 0 && <Text style={[styles.expenseText, { color: colors.danger, marginLeft: 8 }]}>-{section.totalExpense}</Text>}
            </View>
        </View>
    );
};

export const TransactionList = ({
    groupedTransactions,
    categories,
    onView,
    onEdit,
    onDelete,
    searchQuery,
    selectedSpecificDate,
    listHeader,
    wallets
}: {
    groupedTransactions: DailyGroup[],
    categories: Category[],
    onView: (t: Transaction) => void,
    onEdit: (t: Transaction) => void,
    onDelete: (id: string) => void,
    searchQuery: string,
    selectedSpecificDate: Date | null,
    listHeader?: React.ReactElement,
    wallets?: Wallet[]
}) => {
    const theme = useTheme();
    const colors = Colors[theme];
    const [selectedTag, setSelectedTag] = useState<string | null>(null);

    // Extract all unique #tags from all transaction notes
    const allTags = useMemo(() => {
        const tags = new Set<string>();
        // groupedTransactions is DailyGroup[]. Drill down to transactions.
        groupedTransactions.forEach(group => {
            group.data.forEach(t => {
                if (t.note) {
                    const matches = t.note.match(/#[\w-]+/g);
                    if (matches) {
                        matches.forEach(tag => tags.add(tag));
                    }
                }
            });
        });
        return Array.from(tags).sort();
    }, [groupedTransactions]);

    // Apply tag filter to the nested data
    const filteredGroups = useMemo(() => {
        if (!selectedTag) return groupedTransactions;

        return groupedTransactions.map(group => {
            const filteredData = group.data.filter(t => t.note?.includes(selectedTag));
            return {
                ...group,
                data: filteredData
            };
        }).filter(group => group.data.length > 0);
    }, [groupedTransactions, selectedTag]);


    if (filteredGroups.length === 0 && !selectedTag) {
        return (
            <View style={{ flex: 1 }}>
                {listHeader}
                <View style={styles.emptyState}>
                    <View style={[styles.emptyIcon, { backgroundColor: theme === 'dark' ? '#ffffff05' : '#00000005' }]}>
                        <WalletIcon size={24} color={colors.textSecondary} />
                    </View>
                    <Text style={[styles.emptyText, { color: colors.textSecondary }]}>No transactions found.</Text>
                </View>
            </View>
        );
    }

    const renderTagsBar = () => {
        if (allTags.length === 0) return null;

        return (
            <View style={{ marginBottom: 12 }}>
                <ScrollView
                    horizontal
                    showsHorizontalScrollIndicator={false}
                    contentContainerStyle={styles.tagScrollContent}
                >
                    <TouchableOpacity
                        style={[styles.tagPill, !selectedTag && { backgroundColor: theme === 'dark' ? '#333' : '#e0e0e0' }]}
                        onPress={() => setSelectedTag(null)}
                    >
                        <Text style={[styles.tagText, { color: !selectedTag ? colors.text : colors.textSecondary }]}>All</Text>
                    </TouchableOpacity>

                    {allTags.map(tag => (
                        <TouchableOpacity
                            key={tag}
                            style={[
                                styles.tagPill,
                                selectedTag === tag ? { backgroundColor: colors.primary } : { backgroundColor: theme === 'dark' ? '#222' : '#f0f0f0', borderWidth: 1, borderColor: colors.border }
                            ]}
                            onPress={() => setSelectedTag(selectedTag === tag ? null : tag)}
                        >
                            <Hash size={12} color={selectedTag === tag ? '#000' : colors.textSecondary} />
                            <Text style={[
                                styles.tagText,
                                { color: selectedTag === tag ? '#000' : colors.textSecondary }
                            ]}>{tag.substring(1)}</Text>
                        </TouchableOpacity>
                    ))}
                </ScrollView>
            </View>
        );
    };

    return (
        <SectionList
            sections={filteredGroups}
            keyExtractor={(item) => item.id}
            renderItem={({ item }) => (
                <View style={[styles.itemWrapper, { backgroundColor: colors.card }]}>
                    <TransactionItem
                        t={item}
                        category={categories.find(c => c.id === item.categoryId)}
                        wallets={wallets}
                        categories={categories}
                        onView={onView}
                        onEdit={onEdit}
                        onDelete={onDelete}
                    />
                </View>
            )}
            renderSectionHeader={({ section }) => (
                <SectionHeader section={section} />
            )}
            ListHeaderComponent={() => (
                <View>
                    {listHeader}
                    {renderTagsBar()}
                    {filteredGroups.length === 0 && selectedTag && (
                        <View style={styles.emptyState}>
                            <Text style={[styles.emptyText, { color: colors.textSecondary }]}>No matches for {selectedTag}</Text>
                        </View>
                    )}
                </View>
            )}
            contentContainerStyle={{ paddingBottom: 100 }}
            stickySectionHeadersEnabled={false} // Performance optimization for complex lists
            initialNumToRender={15} // Optimizes startup time
            maxToRenderPerBatch={10} // Smooth scrolling
            windowSize={5} // Reduces memory footprint
            showsVerticalScrollIndicator={false}
        />
    );
};

const styles = StyleSheet.create({
    // Section Header Styles
    groupHeader: {
        flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center',
        paddingHorizontal: 14, paddingVertical: 6,
        borderTopLeftRadius: 10, borderTopRightRadius: 10,
        marginTop: 10, // Gap between groups
        borderBottomWidth: 1
    },
    dateNum: { fontSize: 14, fontWeight: 'bold' },
    dayTag: { paddingHorizontal: 6, paddingVertical: 2, borderRadius: 4 },
    dayText: { fontSize: 10 },
    incomeText: { fontSize: 12 },
    expenseText: { fontSize: 12 },

    // Item Styles
    itemWrapper: {
        // Last item border radius handling is complex in SectionList without index checks, 
        // so we just keep the background consistent.
    },
    itemContainer: {
        flexDirection: 'row',
        justifyContent: 'space-between',
        alignItems: 'center',
        padding: 10,
        borderBottomWidth: 1
    },
    leftSection: { flexDirection: 'row', alignItems: 'center', gap: 10 },
    iconBox: { width: 32, height: 32, borderRadius: 10, alignItems: 'center', justifyContent: 'center' },
    row: { flexDirection: 'row', alignItems: 'center', gap: 6 },
    catName: { fontSize: 13, fontWeight: '500' },
    badge: { backgroundColor: '#ffd700', paddingHorizontal: 4, borderRadius: 4 },
    badgeText: { fontSize: 8, color: 'black', fontWeight: 'bold' },
    note: { fontSize: 10 },
    rightSection: { flexDirection: 'row', alignItems: 'center', gap: 10 },
    amount: { fontSize: 13, fontWeight: '600' },
    actionBtn: { padding: 4 },

    // Empty State
    emptyState: { alignItems: 'center', paddingVertical: 40 },
    emptyIcon: { width: 64, height: 64, borderRadius: 32, alignItems: 'center', justifyContent: 'center', marginBottom: 12 },
    emptyText: {},

    rightActionContainer: { flexDirection: 'row', width: 140 },
    rightAction: { flex: 1, justifyContent: 'center', alignItems: 'center' },

    // Tags
    tagScrollContent: { paddingHorizontal: 16, gap: 8, paddingBottom: 8 },
    tagPill: {
        flexDirection: 'row', alignItems: 'center', gap: 4,
        paddingHorizontal: 10, paddingVertical: 5, borderRadius: 14
    },
    tagText: { fontSize: 12, fontWeight: '600' }
});
