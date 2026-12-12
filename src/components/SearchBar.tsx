
import { Search, X } from 'lucide-react-native';
import React from 'react';
import { StyleSheet, TextInput, TouchableOpacity, View } from 'react-native';
import { Colors, useTheme } from '../theme';

export const SearchBar = ({
    value,
    onChange,
    placeholder = "Search transactions..."
}: {
    value: string,
    onChange: (text: string) => void,
    placeholder?: string
}) => {
    const theme = useTheme();
    const colors = Colors[theme];

    return (
        <View style={[styles.container, { backgroundColor: colors.card, borderColor: colors.border }]}>
            <Search size={18} color={colors.textSecondary} style={styles.icon} />
            <TextInput
                style={[styles.input, { color: colors.text }]}
                value={value}
                onChangeText={onChange}
                placeholder={placeholder}
                placeholderTextColor={colors.textSecondary}
            />
            {value.length > 0 && (
                <TouchableOpacity onPress={() => onChange('')} style={[styles.clearBtn, { backgroundColor: colors.border }]}>
                    <X size={16} color={colors.textSecondary} />
                </TouchableOpacity>
            )}
        </View>
    );
};

const styles = StyleSheet.create({
    container: {
        flexDirection: 'row',
        alignItems: 'center',
        borderRadius: 10,
        paddingHorizontal: 10,
        height: 38,
        marginVertical: 6,
        borderWidth: 1,
    },
    icon: { marginRight: 8 },
    input: {
        flex: 1,
        fontSize: 13,
        height: '100%'
    },
    clearBtn: {
        padding: 4,
        borderRadius: 12
    }
});
