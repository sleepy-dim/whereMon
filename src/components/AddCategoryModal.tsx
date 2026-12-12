import { Check, Plus, X } from 'lucide-react-native';
import React, { useState } from 'react';
import {
    KeyboardAvoidingView,
    Modal,
    Platform,
    ScrollView,
    StatusBar,
    StyleSheet,
    Text,
    TextInput,
    TouchableOpacity,
    View
} from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { runOnJS } from 'react-native-reanimated';
import ColorPicker, { HueSlider, OpacitySlider, Panel1, Preview } from 'reanimated-color-picker';
import { CATEGORY_COLORS, CATEGORY_ICONS_GROUPS, ICONS } from '../constants';
import { Colors, useTheme } from '../theme';
import { Category, TransactionType } from '../types';

interface AddCategoryModalProps {
    visible: boolean;
    onClose: () => void;
    onSave: (category: Omit<Category, 'id'>) => void;
    initialCategory?: Category | null;
}

export function AddCategoryModal({ visible, onClose, onSave, initialCategory }: AddCategoryModalProps) {
    const theme = useTheme();
    const colors = Colors[theme];
    const [name, setName] = useState('');
    const [type, setType] = useState<TransactionType>('expense');
    const [selectedColor, setSelectedColor] = useState(CATEGORY_COLORS[0]);
    const [selectedIcon, setSelectedIcon] = useState('MoreHorizontal');
    const [showColorPicker, setShowColorPicker] = useState(false);
    const [budget, setBudget] = useState('');

    React.useEffect(() => {
        if (visible) {
            if (initialCategory) {
                setName(initialCategory.name);
                setType(initialCategory.type as TransactionType);
                setSelectedColor(initialCategory.color);
                setSelectedIcon(initialCategory.icon);
                setBudget(initialCategory.budget ? initialCategory.budget.toString() : '');
            } else {
                setName('');
                setType('expense');
                setSelectedColor(CATEGORY_COLORS[0]);
                setSelectedIcon('MoreHorizontal');
                setBudget('');
            }
        }
    }, [visible, initialCategory]);

    const handleSave = () => {
        if (!name.trim()) return;

        onSave({
            name: name.trim(),
            type,
            color: selectedColor,
            icon: selectedIcon,
            enabled: true,
            ...(type === 'expense' && budget ? { budget: parseFloat(budget) } : {})
        });

        onClose();
    };

    const handleCancel = () => {
        onClose();
    };

    const SelectedIconComponent = ICONS[selectedIcon] || ICONS['MoreHorizontal'];

    return (
        <Modal visible={visible} animationType="slide" presentationStyle="pageSheet">
            <SafeAreaView style={[styles.container, { backgroundColor: colors.background }]}>
                <StatusBar barStyle={theme === 'dark' ? 'light-content' : 'dark-content'} />

                {/* Header */}
                <View style={[styles.header, { borderBottomColor: colors.border }]}>
                    <TouchableOpacity onPress={handleCancel} style={styles.headerButton}>
                        <Text style={{ color: colors.textSecondary, fontSize: 16 }}>Cancel</Text>
                    </TouchableOpacity>
                    <Text style={[styles.title, { color: colors.text }]}>
                        {initialCategory ? 'Edit category' : 'Add category'}
                    </Text>
                    <TouchableOpacity onPress={handleSave} style={styles.headerButton} disabled={!name.trim()}>
                        <Check size={24} color={name.trim() ? colors.primary : colors.textSecondary} />
                    </TouchableOpacity>
                </View>

                <KeyboardAvoidingView
                    behavior={Platform.OS === 'ios' ? 'padding' : undefined}
                    style={{ flex: 1 }}
                >
                    <ScrollView style={styles.content} contentContainerStyle={{ paddingBottom: 40 }}>

                        {/* Type Selector */}
                        <View style={styles.typeContainer}>
                            <TouchableOpacity
                                style={[styles.typeOption, type === 'expense' && { backgroundColor: colors.primary + '20' }]} // Low opacity primary
                                onPress={() => setType('expense')}
                            >
                                <View style={[styles.radioOuter, { borderColor: type === 'expense' ? colors.primary : colors.textSecondary }]}>
                                    {type === 'expense' && <View style={[styles.radioInner, { backgroundColor: colors.primary }]} />}
                                </View>
                                <Text style={[styles.typeText, { color: colors.text }]}>Expense</Text>
                            </TouchableOpacity>

                            <TouchableOpacity
                                style={[styles.typeOption, type === 'income' && { backgroundColor: colors.primary + '20' }]}
                                onPress={() => setType('income')}
                            >
                                <View style={[styles.radioOuter, { borderColor: type === 'income' ? colors.primary : colors.textSecondary }]}>
                                    {type === 'income' && <View style={[styles.radioInner, { backgroundColor: colors.primary }]} />}
                                </View>
                                <Text style={[styles.typeText, { color: colors.text }]}>Income</Text>
                            </TouchableOpacity>
                        </View>

                        {/* Preview & Input */}
                        <View style={[styles.inputContainer, { backgroundColor: colors.card }]}>
                            <View style={[styles.iconPreview, { backgroundColor: selectedColor }]}>
                                <SelectedIconComponent size={24} color="#FFF" />
                            </View>
                            <TextInput
                                style={[styles.input, { color: colors.text }]}
                                placeholder="Please enter the category name"
                                placeholderTextColor={colors.textSecondary}
                                value={name}
                                onChangeText={setName}
                                autoFocus
                            />
                        </View>

                        {/* Budget Input for Expense */}
                        {type === 'expense' && (
                            <View style={[styles.inputContainer, { backgroundColor: colors.card, marginTop: 12 }]}>
                                <Text style={{ color: colors.textSecondary, marginRight: 12, fontWeight: 'bold' }}>Budget</Text>
                                <TextInput
                                    style={[styles.input, { color: colors.text }]}
                                    placeholder="Optional monthly limit..."
                                    placeholderTextColor={colors.textSecondary}
                                    value={budget}
                                    onChangeText={setBudget}
                                    keyboardType="numeric"
                                />
                            </View>
                        )}

                        {/* Colors */}
                        <View style={styles.section}>
                            <View style={styles.colorGrid}>
                                {CATEGORY_COLORS.map((color) => (
                                    <TouchableOpacity
                                        key={color}
                                        style={[styles.colorItem, { backgroundColor: color }]}
                                        onPress={() => setSelectedColor(color)}
                                    >
                                        {selectedColor.toLowerCase() === color.toLowerCase() && <Check size={16} color="#FFF" />}
                                    </TouchableOpacity>
                                ))}
                                {/* Custom Color Trigger */}
                                <TouchableOpacity
                                    style={[styles.colorItem, { backgroundColor: colors.card, borderWidth: 1, borderColor: colors.border }]}
                                    onPress={() => setShowColorPicker(true)}
                                >
                                    <Plus size={20} color={colors.text} />
                                </TouchableOpacity>
                            </View>
                        </View>

                        {/* Icons */}
                        <View style={styles.section}>
                            {CATEGORY_ICONS_GROUPS.map((group) => (
                                <View key={group.title} style={styles.groupContainer}>
                                    <Text style={[styles.groupTitle, { color: colors.textSecondary }]}>{group.title}</Text>
                                    <View style={styles.iconGrid}>
                                        {group.data.map((iconName) => {
                                            const IconComponent = ICONS[iconName];
                                            if (!IconComponent) return null;

                                            const isSelected = selectedIcon === iconName;

                                            return (
                                                <TouchableOpacity
                                                    key={iconName}
                                                    style={[
                                                        styles.iconItem,
                                                        { backgroundColor: colors.card },
                                                        isSelected && { backgroundColor: colors.primary + '20', borderColor: colors.primary, borderWidth: 1 }
                                                    ]}
                                                    onPress={() => setSelectedIcon(iconName)}
                                                >
                                                    <IconComponent
                                                        size={24}
                                                        color={isSelected ? colors.primary : colors.textSecondary}
                                                    />
                                                </TouchableOpacity>
                                            );
                                        })}
                                    </View>
                                </View>
                            ))}
                        </View>

                    </ScrollView>
                </KeyboardAvoidingView>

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
                                value={selectedColor}
                                onComplete={(color) => {
                                    'worklet';
                                    runOnJS(setSelectedColor)(color.hex);
                                }}
                            >
                                <Preview style={{ marginBottom: 16 }} />
                                <Panel1 style={{ height: 160, marginBottom: 16 }} />
                                <HueSlider style={{ marginBottom: 16 }} />
                                <OpacitySlider />
                            </ColorPicker>

                            <TouchableOpacity
                                style={[styles.saveButton, { backgroundColor: colors.primary }]}
                                onPress={() => setShowColorPicker(false)}
                            >
                                <Text style={styles.saveButtonText}>Select Color</Text>
                            </TouchableOpacity>
                        </View>
                    </View>
                </Modal>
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
        justifyContent: 'space-between',
        alignItems: 'center',
        padding: 16,
        borderBottomWidth: 1,
    },
    headerButton: {
        padding: 8,
    },
    title: {
        fontSize: 18,
        fontWeight: '600',
    },
    content: {
        flex: 1,
    },
    typeContainer: {
        flexDirection: 'row',
        justifyContent: 'center',
        gap: 32,
        paddingVertical: 24,
    },
    typeOption: {
        flexDirection: 'row',
        alignItems: 'center',
        gap: 8,
        padding: 8,
        borderRadius: 8,
    },
    typeText: {
        fontSize: 16,
        fontWeight: '500',
    },
    radioOuter: {
        width: 20,
        height: 20,
        borderRadius: 10,
        borderWidth: 2,
        justifyContent: 'center',
        alignItems: 'center',
    },
    radioInner: {
        width: 10,
        height: 10,
        borderRadius: 5,
    },
    inputContainer: {
        flexDirection: 'row',
        alignItems: 'center',
        marginHorizontal: 16,
        padding: 12,
        borderRadius: 12,
        gap: 12,
    },
    iconPreview: {
        width: 48,
        height: 48,
        borderRadius: 24,
        justifyContent: 'center',
        alignItems: 'center',
    },
    input: {
        flex: 1,
        fontSize: 16,
    },
    section: {
        marginTop: 24,
        paddingHorizontal: 16,
    },
    colorGrid: {
        flexDirection: 'row',
        flexWrap: 'wrap',
        gap: 12,
        justifyContent: 'center',
    },
    colorItem: {
        width: 40,
        height: 40,
        borderRadius: 20,
        justifyContent: 'center',
        alignItems: 'center',
    },
    groupContainer: {
        marginBottom: 20,
    },
    groupTitle: {
        fontSize: 14,
        marginBottom: 12,
        marginLeft: 4,
    },
    iconGrid: {
        flexDirection: 'row',
        flexWrap: 'wrap',
        gap: 16,
    },
    iconItem: {
        width: 48,
        height: 48,
        borderRadius: 24,
        justifyContent: 'center',
        alignItems: 'center',
    },
    modalOverlay: {
        flex: 1,
        backgroundColor: 'rgba(0,0,0,0.5)',
        justifyContent: 'center',
        padding: 20
    },
    pickerContainer: {
        borderRadius: 16,
        padding: 20,
        borderWidth: 1,
    },
    pickerHeader: {
        flexDirection: 'row',
        justifyContent: 'space-between',
        alignItems: 'center',
        marginBottom: 20
    },
    pickerTitle: {
        fontSize: 18,
        fontWeight: '600'
    },
    saveButton: {
        marginTop: 20,
        padding: 12,
        borderRadius: 8,
        alignItems: 'center'
    },
    saveButtonText: {
        color: '#FFF',
        fontWeight: '600',
        fontSize: 16
    }
});
