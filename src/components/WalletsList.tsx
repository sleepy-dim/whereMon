import { Banknote, Building, Coins, CreditCard, Landmark, PiggyBank, Plus, Wallet as WalletIcon } from 'lucide-react-native';
import React from 'react';
import { ScrollView, StyleSheet, Text, TouchableOpacity, View } from 'react-native';
import { Colors, useTheme } from '../theme';
import { AppSettings, Wallet } from '../types';
import { formatCurrency } from '../utils';

const getWalletIcon = (iconName: string, color: string) => {
    const props = { size: 24, color };
    switch (iconName) {
        case 'Wallet': return <WalletIcon {...props} />;
        case 'CreditCard': return <CreditCard {...props} />;
        case 'Banknote': return <Banknote {...props} />;
        case 'Landmark': return <Landmark {...props} />;
        case 'PiggyBank': return <PiggyBank {...props} />;
        case 'Coins': return <Coins {...props} />;
        case 'Building': return <Building {...props} />;
        default: return <WalletIcon {...props} />;
    }
};

export const WalletsList = ({
    wallets,
    settings,
    onAdd,
    onEdit
}: {
    wallets: Wallet[],
    settings: AppSettings,
    onAdd: () => void,
    onEdit: (wallet: Wallet) => void
}) => {
    const theme = useTheme();
    const colors = Colors[theme];

    const dStyles = {
        text: { color: colors.text },
        textSec: { color: colors.textSecondary },
        card: { backgroundColor: colors.card, borderColor: colors.border },
    };

    return (
        <View style={styles.container}>
            <View style={styles.headerRow}>
                <Text style={[styles.headerTitle, dStyles.textSec]}>Accounts & Wallets</Text>
                <TouchableOpacity onPress={onAdd}>
                    <Plus size={20} color={colors.primary} />
                </TouchableOpacity>
            </View>

            <ScrollView horizontal showsHorizontalScrollIndicator={false} contentContainerStyle={styles.scrollContent}>
                {wallets.map(wallet => (
                    <TouchableOpacity
                        key={wallet.id}
                        style={[styles.walletCard, dStyles.card, { borderLeftWidth: 4, borderLeftColor: wallet.color }]}
                        onPress={() => onEdit(wallet)}
                    >
                        <View style={styles.walletHeader}>
                            {getWalletIcon(wallet.icon, wallet.color)}
                            <Text style={[styles.walletName, dStyles.textSec]} numberOfLines={1}>{wallet.name}</Text>
                        </View>
                        <Text style={[styles.walletBalance, dStyles.text]}>
                            {formatCurrency(wallet.balance, settings.currency)}
                        </Text>
                    </TouchableOpacity>
                ))}

                {wallets.length === 0 && (
                    <TouchableOpacity style={[styles.emptyCard, dStyles.card]} onPress={onAdd}>
                        <Plus size={24} color={colors.textSecondary} />
                        <Text style={[styles.emptyText, dStyles.textSec]}>Add Account</Text>
                    </TouchableOpacity>
                )}
            </ScrollView>
        </View>
    );
};

const styles = StyleSheet.create({
    container: { marginBottom: 24 },
    headerRow: { flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center', marginBottom: 12, paddingHorizontal: 16 },
    headerTitle: { fontSize: 14, fontWeight: 'bold', textTransform: 'uppercase' },
    scrollContent: { paddingHorizontal: 16, gap: 12 },
    walletCard: {
        width: 140,
        padding: 16,
        borderRadius: 16,
        borderWidth: 1,
        justifyContent: 'space-between'
    },
    walletHeader: { flexDirection: 'row', alignItems: 'center', gap: 8, marginBottom: 12 },
    walletName: { fontSize: 14, flex: 1 },
    walletBalance: { fontSize: 18, fontWeight: 'bold' },
    emptyCard: {
        width: 140,
        padding: 16,
        borderRadius: 16,
        borderWidth: 1,
        borderStyle: 'dashed',
        alignItems: 'center',
        justifyContent: 'center',
        gap: 8
    },
    emptyText: { fontSize: 14, fontWeight: '500' }
});
