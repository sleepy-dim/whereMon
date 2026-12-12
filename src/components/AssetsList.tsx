import { Banknote, Bitcoin, Building, Coins, HelpCircle, Plus, TrendingUp } from 'lucide-react-native';
import React from 'react';
import { ScrollView, StyleSheet, Text, TouchableOpacity, View } from 'react-native';
import { Colors, useTheme } from '../theme';
import { AppSettings, Asset } from '../types';
import { formatCurrency } from '../utils';

// Helper to get icon
const getAssetIcon = (type: Asset['type'], color: string) => {
    const props = { size: 20, color: 'white' };
    switch (type) {
        case 'cash': return <Banknote {...props} />;
        case 'crypto': return <Bitcoin {...props} />;
        case 'gold': return <Coins {...props} />;
        case 'stock': return <TrendingUp {...props} />;
        case 'real_estate': return <Building {...props} />;
        default: return <HelpCircle {...props} />;
    }
};

const getAssetColor = (type: Asset['type']) => {
    switch (type) {
        case 'cash': return '#4ecdc4';
        case 'crypto': return '#f7931a';
        case 'gold': return '#ffd700';
        case 'stock': return '#ff6b6b';
        case 'real_estate': return '#a0a0a0';
        default: return '#6c5ce7';
    }
};

export const AssetsList = ({
    assets,
    settings,
    onAdd,
    onEdit,
    onDelete,
    onToggleInclude
}: {
    assets: Asset[],
    settings: AppSettings,
    onAdd: () => void,
    onEdit: (asset: Asset) => void,
    onDelete: (id: string) => void,
    onToggleInclude: (enabled: boolean) => void
}) => {
    const theme = useTheme();
    const colors = Colors[theme];

    // Calculate Total
    const totalAssets = assets.reduce((sum, a) => sum + a.amount, 0);

    const dStyles = {
        text: { color: colors.text },
        textSec: { color: colors.textSecondary },
        card: { backgroundColor: colors.card, borderColor: colors.border },
    };

    return (
        <ScrollView style={[styles.container, { backgroundColor: colors.background }]}>

            {/* Header / Summary Card */}
            <View style={[styles.totalCard, { backgroundColor: colors.card, borderColor: colors.primary }]}>
                <View>
                    <Text style={[styles.totalLabel, { color: colors.textSecondary }]}>Total Assets</Text>
                    <Text style={[styles.totalValue, { color: colors.primary }]}>
                        {formatCurrency(totalAssets, settings.currency)}
                    </Text>
                </View>
                <TouchableOpacity onPress={onAdd} style={[styles.addBtn, { backgroundColor: colors.primary }]}>
                    <Plus size={24} color="black" />
                </TouchableOpacity>
            </View>

            {/* Empty State */}
            {assets.length === 0 && (
                <View style={styles.emptyState}>
                    <Coins size={48} color={colors.textSecondary} opacity={0.5} />
                    <Text style={[styles.emptyText, dStyles.textSec]}>No assets tracked yet.</Text>
                    <Text style={[styles.emptySub, dStyles.textSec]}>Add your savings, crypto, or investments.</Text>
                </View>
            )}

            {/* List */}
            <View style={styles.list}>
                {assets.map((asset) => (
                    <TouchableOpacity
                        key={asset.id}
                        style={[styles.assetItem, dStyles.card]}
                        onPress={() => onEdit(asset)}
                        onLongPress={() => onDelete(asset.id)}
                    >
                        <View style={[styles.iconBox, { backgroundColor: getAssetColor(asset.type) }]}>
                            {getAssetIcon(asset.type, 'white')}
                        </View>
                        <View style={styles.assetInfo}>
                            <Text style={[styles.assetName, dStyles.text]}>{asset.name}</Text>
                            <Text style={[styles.assetType, dStyles.textSec]}>{asset.type.replace('_', ' ')}</Text>
                        </View>
                        <View style={styles.assetRight}>
                            <Text style={[styles.assetAmount, dStyles.text]}>
                                {formatCurrency(asset.amount, settings.currency)}
                            </Text>
                            {asset.note ? <Text style={[styles.assetNote, dStyles.textSec]} numberOfLines={1}>{asset.note}</Text> : null}
                        </View>
                    </TouchableOpacity>
                ))}
            </View>

            {/* Settings / Info */}
            <View style={styles.footer}>
                <Text style={[styles.footerText, dStyles.textSec]}>
                    Long press an item to delete.
                </Text>
            </View>

        </ScrollView>
    );
};

const styles = StyleSheet.create({
    container: { flex: 1, padding: 16 },
    totalCard: {
        padding: 24,
        borderRadius: 20,
        flexDirection: 'row',
        justifyContent: 'space-between',
        alignItems: 'center',
        marginBottom: 24,
        borderWidth: 1,
        elevation: 4,
        shadowColor: '#000', shadowOffset: { width: 0, height: 2 }, shadowOpacity: 0.2, shadowRadius: 4
    },
    totalLabel: { fontSize: 14, fontWeight: 'bold', textTransform: 'uppercase', opacity: 0.8, marginBottom: 4 },
    totalValue: { fontSize: 32, fontWeight: 'bold' },
    addBtn: { width: 48, height: 48, borderRadius: 24, alignItems: 'center', justifyContent: 'center' },

    emptyState: { alignItems: 'center', justifyContent: 'center', marginTop: 40, gap: 12 },
    emptyText: { fontSize: 18, fontWeight: 'bold' },
    emptySub: { fontSize: 14 },

    list: { gap: 12, paddingBottom: 40 },
    assetItem: {
        flexDirection: 'row',
        alignItems: 'center',
        padding: 16,
        borderRadius: 16,
        borderWidth: 1
    },
    iconBox: { width: 44, height: 44, borderRadius: 22, alignItems: 'center', justifyContent: 'center', marginRight: 16 },
    assetInfo: { flex: 1 },
    assetName: { fontSize: 16, fontWeight: 'bold' },
    assetType: { fontSize: 12, textTransform: 'capitalize', marginTop: 2 },
    assetRight: { alignItems: 'flex-end' },
    assetAmount: { fontSize: 16, fontWeight: 'bold' },
    assetNote: { fontSize: 10, marginTop: 2, maxWidth: 100 },

    footer: { marginTop: 20, alignItems: 'center', paddingBottom: 40 },
    footerText: { fontSize: 12, fontStyle: 'italic' }
});
