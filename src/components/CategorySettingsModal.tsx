import { ArrowLeft, ChevronDown, ChevronUp, MinusCircle, Pencil } from 'lucide-react-native';
import React, { useState } from 'react';
import {
    Modal,
    ScrollView,
    StatusBar,
    StyleSheet,
    Text,
    TouchableOpacity,
    View,
} from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { ICONS } from '../constants';
import { Colors, useTheme } from '../theme';
import { Category, TransactionType } from '../types';

interface CategorySettingsModalProps {
    visible: boolean;
    onClose: () => void;
    categories: Category[];
    onDeleteCategory: (id: string) => void;
    onEditCategory: (category: Category) => void;
    onReorderCategory: (id: string, direction: 'up' | 'down') => void;
    onAddPress: () => void;
}

export function CategorySettingsModal({
    visible,
    onClose,
    categories,
    onDeleteCategory,
    onEditCategory,
    onReorderCategory,
    onAddPress,
}: CategorySettingsModalProps) {
    const theme = useTheme();
    const colors = Colors[theme];
    const [typeFilter, setTypeFilter] = useState<TransactionType>('expense');

    const filteredCategories = categories.filter(c => c.type === typeFilter);

    return (
        <Modal visible={visible} animationType="slide" presentationStyle="pageSheet">
            <SafeAreaView style={[styles.container, { backgroundColor: colors.background }]}>
                <StatusBar barStyle={theme === 'dark' ? 'light-content' : 'dark-content'} />

                {/* Header */}
                <View style={[styles.header, { borderBottomColor: colors.border }]}>
                    <TouchableOpacity onPress={onClose} style={styles.headerButton}>
                        <ArrowLeft size={24} color={colors.text} />
                    </TouchableOpacity>
                    <Text style={[styles.title, { color: colors.text }]}>Category settings</Text>
                    <View style={styles.headerButton} />
                </View>

                {/* Type Tabs */}
                <View style={[styles.tabContainer, { backgroundColor: colors.card, borderColor: colors.border }]}>
                    <TouchableOpacity
                        style={[styles.tab, typeFilter === 'expense' && [styles.activeTab, { backgroundColor: colors.border }]]}
                        onPress={() => setTypeFilter('expense')}
                    >
                        <Text style={[styles.tabText, { color: typeFilter === 'expense' ? colors.text : colors.textSecondary }]}>
                            Expense
                        </Text>
                    </TouchableOpacity>
                    <TouchableOpacity
                        style={[styles.tab, typeFilter === 'income' && [styles.activeTab, { backgroundColor: colors.border }]]}
                        onPress={() => setTypeFilter('income')}
                    >
                        <Text style={[styles.tabText, { color: typeFilter === 'income' ? colors.text : colors.textSecondary }]}>
                            Income
                        </Text>
                    </TouchableOpacity>
                </View>

                {/* Category List */}
                <ScrollView style={styles.listContainer} contentContainerStyle={{ paddingBottom: 100 }}>
                    {filteredCategories.map(cat => {
                        const IconComponent = ICONS[cat.icon as keyof typeof ICONS] || ICONS['MoreHorizontal'];

                        return (
                            <View key={cat.id} style={[styles.listItem, { borderBottomColor: colors.border }]}>
                                {/* Delete Button */}
                                <TouchableOpacity onPress={() => onDeleteCategory(cat.id)} style={styles.iconButton}>
                                    <MinusCircle size={24} color={colors.danger} fill={colors.danger} opacity={0.8} />
                                </TouchableOpacity>

                                {/* Category Icon */}
                                <View style={[styles.catIcon, { backgroundColor: cat.color }]}>
                                    <IconComponent size={20} color="white" />
                                </View>

                                {/* Category Name */}
                                <Text style={[styles.catName, { color: colors.text }]}>{cat.name}</Text>

                                {/* Edit Button */}
                                <TouchableOpacity onPress={() => onEditCategory(cat)} style={styles.iconButton}>
                                    <Pencil size={20} color={colors.textSecondary} />
                                </TouchableOpacity>

                                {/* Move Up */}
                                <TouchableOpacity onPress={() => onReorderCategory(cat.id, 'up')} style={styles.iconButtonSmall}>
                                    <ChevronUp size={20} color={colors.textSecondary} />
                                </TouchableOpacity>

                                {/* Move Down */}
                                <TouchableOpacity onPress={() => onReorderCategory(cat.id, 'down')} style={styles.iconButtonSmall}>
                                    <ChevronDown size={20} color={colors.textSecondary} />
                                </TouchableOpacity>
                            </View>
                        );
                    })}
                </ScrollView>

                {/* Add Category Button Box */}
                <View style={[styles.footer, { backgroundColor: colors.background }]}>
                    <TouchableOpacity style={[styles.addButton, { backgroundColor: colors.primary }]} onPress={onAddPress}>
                        <Text style={styles.addButtonText}>+ Add category</Text>
                    </TouchableOpacity>
                </View>
            </SafeAreaView>
        </Modal>
    );
}

const styles = StyleSheet.create({
    container: {
        flex: 1,
    },
    header: {
        flexDirection: 'row',
        alignItems: 'center',
        justifyContent: 'space-between',
        padding: 16,
        borderBottomWidth: 1,
    },
    headerButton: {
        width: 40,
        alignItems: 'center',
        justifyContent: 'center',
    },
    title: {
        fontSize: 18,
        fontWeight: 'bold',
    },
    tabContainer: {
        flexDirection: 'row',
        marginHorizontal: 16,
        marginBottom: 16,
        borderRadius: 8,
        padding: 4,
        borderWidth: 1,
    },
    tab: {
        flex: 1,
        paddingVertical: 10,
        alignItems: 'center',
        borderRadius: 6,
    },
    activeTab: {
        // dynamic based on theme.
    },
    tabText: {
        fontSize: 16,
        fontWeight: '500',
    },
    listContainer: {
        flex: 1,
    },
    listItem: {
        flexDirection: 'row',
        alignItems: 'center',
        paddingVertical: 12,
        paddingHorizontal: 8,
        borderBottomWidth: 1,
    },
    iconButton: {
        padding: 8,
    },
    iconButtonSmall: {
        padding: 4,
    },
    catIcon: {
        width: 36,
        height: 36,
        borderRadius: 18,
        alignItems: 'center',
        justifyContent: 'center',
        marginLeft: 8,
        marginRight: 16,
    },
    catName: {
        flex: 1,
        fontSize: 16,
        fontWeight: '500',
    },
    footer: {
        position: 'absolute',
        bottom: 0,
        left: 0,
        right: 0,
        padding: 16,
        paddingBottom: 32, // Extra padding for safe area
    },
    addButton: {
        padding: 16,
        borderRadius: 12,
        alignItems: 'center',
        justifyContent: 'center',
    },
    addButtonText: {
        color: 'black',
        fontSize: 16,
        fontWeight: 'bold',
    },
});
