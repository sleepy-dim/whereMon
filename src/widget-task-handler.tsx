/* eslint-disable react-native/no-inline-styles */
import AsyncStorage from '@react-native-async-storage/async-storage';
import * as Notifications from 'expo-notifications';
import React from 'react';
import { FlexWidget, ImageWidget, TextWidget, WidgetTaskHandlerProps } from 'react-native-android-widget';

interface Transaction {
    id: string;
    amount: number;
    type: 'expense' | 'income';
    date: string;
}

export async function widgetTaskHandler(props: WidgetTaskHandlerProps) {
    // Handle Quick Save from Widget
    if (props.widgetAction === 'WIDGET_CLICK' && props.clickActionData?.action === 'QUICK_SAVE') {
        try {
            const { amount, type } = props.clickActionData;
            const [transactionsStr, settingsStr, categoriesStr] = await Promise.all([
                AsyncStorage.getItem('transactions'),
                AsyncStorage.getItem('settings'),
                AsyncStorage.getItem('categories'),
            ]);

            const settings = settingsStr ? JSON.parse(settingsStr) : {};
            const categories = categoriesStr ? JSON.parse(categoriesStr) : [];
            const transactions = transactionsStr ? JSON.parse(transactionsStr) : [];

            const defaultId = type === 'expense' ? settings.defaultExpenseCategoryId : settings.defaultIncomeCategoryId;
            const targetCat = categories.find((c: any) => c.id === defaultId) 
                            || categories.find((c: any) => c.type === type && c.enabled)
                            || { id: 'other', name: 'Other' };
            
            const categoryName = targetCat.name || 'Category';

            const newTransaction = {
                id: Date.now().toString() + Math.random().toString().slice(2, 6),
                amount: Number(amount),
                type: type,
                categoryId: targetCat.id,
                date: new Date().toISOString().split('T')[0],
                note: 'Quick Save (Widget)'
            };

            const updatedTransactions = [newTransaction, ...transactions];
            await AsyncStorage.setItem('transactions', JSON.stringify(updatedTransactions));

            // Show Confirmation Notification (Loud & Auto-dismissing)
            const CONFIRM_CHANNEL = 'quick_confirm_v1';
            await Notifications.setNotificationChannelAsync(CONFIRM_CHANNEL, {
                name: 'Quick Confirmations',
                importance: Notifications.AndroidImportance.HIGH,
                sound: 'default',
                enableVibrate: true,
            });

            const notifId = await Notifications.scheduleNotificationAsync({
                content: {
                    title: 'Transaction Saved',
                    body: `${type === 'expense' ? '-' : '+'}${amount} added to ${categoryName}`,
                    data: { action: 'TAP' },
                    // @ts-ignore
                    channelId: CONFIRM_CHANNEL,
                    priority: Notifications.AndroidNotificationPriority.HIGH,
                },
                trigger: null,
            });

            // Auto-dismiss from tray after 3 seconds
            setTimeout(() => {
                Notifications.dismissNotificationAsync(notifId).catch(() => {});
            }, 3000);
        } catch (error) {
            console.error("Widget Quick Save Error:", error);
        }
    }

    let income = 0;
    let expense = 0;
    let currency = 'USD';
    let totalBudget = 0;
    let widgetShortcuts = [10, 50, 100];

    try {
        const [transactionsStr, settingsStr, categoriesStr, walletsStr] = await Promise.all([
            AsyncStorage.getItem('transactions'),
            AsyncStorage.getItem('settings'),
            AsyncStorage.getItem('categories'),
            AsyncStorage.getItem('wallets')
        ]);

        let excludedWalletIds: string[] = [];
        if (walletsStr) {
            const wallets = JSON.parse(walletsStr);
            excludedWalletIds = wallets.filter((w: any) => w.excludeFromTotal).map((w: any) => w.id);
        }

        if (settingsStr) {
            const settings = JSON.parse(settingsStr);
            currency = settings.currency || 'USD';
            if (settings.widgetShortcuts && settings.widgetShortcuts.length > 0) {
                widgetShortcuts = settings.widgetShortcuts;
            }
        }

        if (categoriesStr) {
            const categories = JSON.parse(categoriesStr);
            categories.forEach((c: any) => {
                if (c.budget) totalBudget += c.budget;
            });
        }

        const now = new Date();
        const currentMonth = now.getMonth();
        const currentYear = now.getFullYear();

        if (transactionsStr) {
            const transactions: Transaction[] = JSON.parse(transactionsStr);
            transactions.forEach(t => {
                // Skip excluded wallets
                if ((t as any).walletId && excludedWalletIds.includes((t as any).walletId)) return;

                const parts = t.date.split('-').map(Number);
                const tMonth = parts[1] - 1;
                const tYear = parts[0];

                if (tMonth === currentMonth && tYear === currentYear) {
                    if (t.type === 'income') {
                        income += t.amount;
                    } else if (t.type === 'expense') {
                        expense += t.amount;
                    }
                }
            });
        }
    } catch (e) {
        console.error("Widget fetch error", e);
    }

    const balance = income - expense;

    const formatMoney = (amount: number) => {
        const symbolMap: Record<string, string> = { USD: '$', EUR: '€', GBP: '£', JPY: '¥', INR: '₹', PKR: 'Rs', SAR: 'SAR', AED: 'AED', CAD: 'CA$', AUD: 'A$' };
        const symbol = symbolMap[currency] || '$';
        const absAmount = Math.abs(amount);
        const formatted = absAmount >= 1000 ? `${(absAmount / 1000).toFixed(1)}k` : absAmount.toFixed(0);
        return `${amount < 0 ? '-' : ''}${symbol}${formatted}`;
    };

    const monthNames = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
    const now = new Date();
    const currentMonthLabel = `${monthNames[now.getMonth()]} ${now.getFullYear()}`;

    switch (props.widgetAction) {
        case 'WIDGET_ADDED':
        case 'WIDGET_UPDATE':
        case 'WIDGET_RESIZED':
        case 'WIDGET_CLICK':
            props.renderWidget(
                <FlexWidget style={{
                    width: 'match_parent',
                    height: 'match_parent',
                    backgroundColor: '#121212',
                    borderRadius: 24,
                    padding: 10, // Reduced from 12
                    justifyContent: 'center',
                } as any}>
                    {/* Header: Month and Year (Left) | Branding Pill (Right) */}
                    <FlexWidget style={{
                        flexDirection: 'row',
                        justifyContent: 'space-between',
                        alignItems: 'center',
                        marginBottom: 12,
                        width: 'match_parent',
                        paddingHorizontal: 4,
                    } as any}>
                        <TextWidget
                            style={{
                                color: '#FFFFFF',
                                fontSize: 16,
                                fontWeight: 'bold'
                            } as any}
                            text={currentMonthLabel}
                        />

                        <FlexWidget style={{
                            backgroundColor: '#FF9500', // Changed to Orange
                            paddingHorizontal: 12,
                            paddingVertical: 5,
                            borderRadius: 14,
                            flexDirection: 'row',
                            alignItems: 'center',
                            justifyContent: 'center'
                        } as any}>
                             <TextWidget
                                style={{ color: '#000000', fontSize: 11, fontWeight: 'bold' } as any}
                                text="Where Money"
                             />
                        </FlexWidget>
                    </FlexWidget>

                    {/* Stats: Expenses, Income, Balance (3 Columns) */}
                    <FlexWidget style={{ flexDirection: 'row', width: 'match_parent', marginBottom: 10, justifyContent: 'space-between' } as any}>
                        <FlexWidget style={{ flex: 1, alignItems: 'center' } as any}>
                            <TextWidget style={{ color: '#8E8E93', fontSize: 10, marginBottom: 2 } as any} text="Expense" />
                            <TextWidget style={{ color: '#FFFFFF', fontSize: 14, fontWeight: 'bold' } as any} text={formatMoney(expense).replace('-', '')} />
                        </FlexWidget>
                        
                        <FlexWidget style={{ flex: 1, alignItems: 'center' } as any}>
                            <TextWidget style={{ color: '#8E8E93', fontSize: 10, marginBottom: 2 } as any} text="Income" />
                            <TextWidget style={{ color: '#FFFFFF', fontSize: 14, fontWeight: 'bold' } as any} text={formatMoney(income)} />
                        </FlexWidget>
                
                        <FlexWidget style={{ flex: 1, alignItems: 'center' } as any}>
                            <TextWidget style={{ color: '#8E8E93', fontSize: 10, marginBottom: 2 } as any} text="Balance" />
                            <TextWidget style={{ color: '#FFFFFF', fontSize: 14, fontWeight: 'bold' } as any} text={formatMoney(balance)} />
                        </FlexWidget>
                    </FlexWidget>

                    {/* Action Buttons */}
                    <FlexWidget style={{ flexDirection: 'row', width: 'match_parent', marginBottom: 8 } as any}>
                        <FlexWidget
                            style={{ 
                                flex: 1, 
                                height: 36, // Reduced from 40
                                borderRadius: 12, 
                                flexDirection: 'row', 
                                alignItems: 'center', 
                                justifyContent: 'center', 
                                backgroundColor: '#212121', 
                                marginRight: 8 // Reduced from 12
                            } as any}
                            clickAction="OPEN_URI"
                            clickActionData={{ uri: 'wheremoney://?action=add-expense' }}
                        >
                            <TextWidget style={{ color: '#FFFFFF', fontSize: 13, fontWeight: 'bold', marginRight: 4 } as any} text="+" />
                            <TextWidget style={{ color: '#FFFFFF', fontSize: 11, fontWeight: 'bold' } as any} text="Expense" />
                        </FlexWidget>

                        <FlexWidget
                            style={{ 
                                flex: 1, 
                                height: 36, // Reduced from 40
                                borderRadius: 12, 
                                flexDirection: 'row', 
                                alignItems: 'center', 
                                justifyContent: 'center', 
                                backgroundColor: '#212121' 
                            } as any}
                            clickAction="OPEN_URI"
                            clickActionData={{ uri: 'wheremoney://?action=add-income' }}
                        >
                            <TextWidget style={{ color: '#FFFFFF', fontSize: 13, fontWeight: 'bold', marginRight: 4 } as any} text="+" />
                            <TextWidget style={{ color: '#FFFFFF', fontSize: 11, fontWeight: 'bold' } as any} text="Income" />
                        </FlexWidget>
                    </FlexWidget>

                    {/* Quick Add Buttons */}
                    <FlexWidget style={{ flexDirection: 'row', justifyContent: 'space-between', width: 'match_parent' } as any}>
                        {widgetShortcuts.slice(0, 3).map((amount, idx) => (
                           <FlexWidget 
                                key={idx}
                                style={{ flex: 1, height: 36, borderRadius: 8, backgroundColor: '#2C2C2E', justifyContent: 'center', alignItems: 'center', marginLeft: idx > 0 ? 8 : 0 } as any}
                                clickAction="TASK"
                                clickActionData={{ 
                                    action: 'QUICK_SAVE', 
                                    amount: amount, 
                                    type: 'expense' 
                                }}
                           >
                               <TextWidget style={{ color: '#FFD700', fontSize: 13, fontWeight: 'bold' } as any} text={`-${amount}`} />
                           </FlexWidget>
                        ))}
                    </FlexWidget>
                </FlexWidget>
            );
            break;
    }
}
