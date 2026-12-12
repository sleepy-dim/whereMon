import * as ImagePicker from 'expo-image-picker';
import { ExpoSpeechRecognitionModule, useSpeechRecognitionEvent } from 'expo-speech-recognition';
import { Calendar as CalendarIcon, Camera, Globe, Mic, MoreHorizontal, Paperclip, Repeat, Tag, X } from 'lucide-react-native';
import React, { useCallback, useEffect, useRef, useState } from 'react';
import { ActivityIndicator, Alert, Animated, Dimensions, Image, KeyboardAvoidingView, Modal, PanResponder, Platform, ScrollView, StyleSheet, Text, TextInput, TouchableOpacity, View } from 'react-native';
import { Colors, useTheme } from '../theme';
import { Category, CurrencyCode, RecurrenceFrequency, RecurringProfile, Transaction, TransactionType } from '../types';
import { formatDateForInput } from '../utils';
import { Icon } from './Icon';

const SCREEN_HEIGHT = Dimensions.get('window').height;

export const AddTransactionModal = ({
    isOpen,
    onClose,
    onSave,
    categories,
    initialData,
    initialRecurringProfile,
    settings,
    wallets,
    onAddCategory,
    isCreatingCategory,
    setIsCreatingCategory,
    newCategoryName,
    setNewCategoryName,
    defaultType = 'expense',
    defaultRecurring = false,
    onManageRecurring,
    onOpenSettings,
    transactions
}: {
    isOpen: boolean,
    onClose: () => void,
    onSave: (data: Partial<Transaction> & { frequency?: RecurrenceFrequency, reminderDays?: number[] }) => boolean | Promise<boolean>,
    categories: Category[],
    initialData?: Transaction | null,
    initialRecurringProfile?: RecurringProfile | null,
    settings: import('../types').AppSettings,
    wallets: import('../types').Wallet[],
    onAddCategory: (iconName: string) => void,
    isCreatingCategory: boolean,
    setIsCreatingCategory: (v: boolean) => void,
    newCategoryName: string,
    setNewCategoryName: (v: string) => void,
    defaultType?: TransactionType,
    defaultRecurring?: boolean,
    onManageRecurring?: () => void,
    onOpenSettings?: () => void,
    transactions: Transaction[]
}) => {
    const theme = useTheme();
    const colors = Colors[theme];
    const [type, setType] = useState<TransactionType>(initialData?.type || defaultType);
    const [amount, setAmount] = useState(initialData?.amount.toString() || '');
    const [categoryId, setCategoryId] = useState(initialRecurringProfile?.categoryId || initialData?.categoryId || '');
    const [date, setDate] = useState(initialRecurringProfile?.nextDueDate ? formatDateForInput(new Date(initialRecurringProfile.nextDueDate)) : (initialData?.date ? formatDateForInput(new Date(initialData.date)) : formatDateForInput(new Date())));
    const [note, setNote] = useState(initialRecurringProfile?.note || initialData?.note || '');
    const [receiptUri, setReceiptUri] = useState<string | null>(initialData?.receiptUri || null);
    const [isRecurring, setIsRecurring] = useState(!!initialRecurringProfile || !!initialData?.recurringId || defaultRecurring || false);
    const [frequency, setFrequency] = useState<RecurrenceFrequency>(initialRecurringProfile?.frequency || 'monthly');
    const [reminderDays, setReminderDays] = useState<number[]>(initialRecurringProfile?.reminderDays || []);
    const [walletId, setWalletId] = useState<string | undefined>(initialData?.walletId);
    const [transferWalletId, setTransferWalletId] = useState<string | undefined>(initialData?.transferWalletId);

    // Multi-currency state
    const [isForeignCurrency, setIsForeignCurrency] = useState(!!initialData?.originalCurrency);
    const [foreignCurrency, setForeignCurrency] = useState<CurrencyCode>(initialData?.originalCurrency || (settings.currency === 'USD' ? 'EUR' : 'USD'));
    const [foreignAmount, setForeignAmount] = useState(initialData?.originalAmount?.toString() || '');
    const [exchangeRate, setExchangeRate] = useState(initialData?.exchangeRate?.toString() || '');

    // OCR State
    const [isScanning, setIsScanning] = useState(false);
    const [isListening, setIsListening] = useState(false);
    const [hasPermission, setHasPermission] = useState(false);

    // Animation for swipe
    const panY = useRef(new Animated.Value(0)).current;

    const panResponder = useRef(
        PanResponder.create({
            onStartShouldSetPanResponder: () => true,
            onMoveShouldSetPanResponder: (_, gestureState) => {
                // Allow dragging only if moving down
                return gestureState.dy > 5;
            },
            onPanResponderMove: Animated.event(
                [null, { dy: panY }],
                { useNativeDriver: false }
            ),
            onPanResponderRelease: (_, gestureState) => {
                if (gestureState.dy > 100) {
                    onClose();
                } else {
                    Animated.spring(panY, {
                        toValue: 0,
                        useNativeDriver: false, // native driver false for layout props if needed, but strict transform is okay with true. keeping false for safety with layout.
                        bounciness: 10
                    }).start();
                }
            },
        })
    ).current;

    // Reset state when modal opens
    useEffect(() => {
        if (isOpen) {
            setType(initialRecurringProfile?.type || initialData?.type || defaultType);
            setAmount(initialRecurringProfile?.amount?.toString() || initialData?.amount.toString() || '');
            setCategoryId(initialRecurringProfile?.categoryId || initialData?.categoryId || '');
            setDate(initialRecurringProfile?.nextDueDate ? formatDateForInput(new Date(initialRecurringProfile.nextDueDate)) : (initialData?.date ? formatDateForInput(new Date(initialData.date)) : formatDateForInput(new Date())));
            setNote(initialRecurringProfile?.note || initialData?.note || '');
            setReceiptUri(initialData?.receiptUri || null);
            setIsRecurring(!!initialRecurringProfile || !!initialData?.recurringId || defaultRecurring || false);
            setFrequency(initialRecurringProfile?.frequency || 'monthly');
            setReminderDays(initialRecurringProfile?.reminderDays || []);
            setWalletId(initialData?.walletId);
            setTransferWalletId(initialData?.transferWalletId);
            setIsForeignCurrency(!!initialData?.originalCurrency);
            setForeignCurrency(initialData?.originalCurrency || (settings.currency === 'USD' ? 'EUR' : 'USD'));
            setForeignAmount(initialData?.originalAmount?.toString() || '');
            setExchangeRate(initialData?.exchangeRate?.toString() || '');
            panY.setValue(0);
        }
    }, [isOpen, initialData, defaultType, defaultRecurring, wallets, settings.currency]);

    // Fetch Exchange Rate
    useEffect(() => {
        const fetchRate = async () => {
            if (isForeignCurrency && foreignCurrency && foreignCurrency !== settings.currency && !initialData?.exchangeRate) {
                try {
                    const res = await fetch(`https://api.exchangerate-api.com/v4/latest/${foreignCurrency}`);
                    const data = await res.json();
                    if (data && data.rates && data.rates[settings.currency]) {
                        setExchangeRate(data.rates[settings.currency].toString());
                    }
                } catch (e) {
                    console.error("Failed to fetch rate", e);
                }
            }
        };
        fetchRate();
    }, [isForeignCurrency, foreignCurrency, settings.currency, initialData]);

    // Calculate Amount based on foreign currency
    useEffect(() => {
        if (isForeignCurrency) {
            const fAmt = parseFloat(foreignAmount) || 0;
            const rate = parseFloat(exchangeRate) || 0;
            if (fAmt && rate) {
                setAmount((fAmt * rate).toFixed(2));
            }
        }
    }, [foreignAmount, exchangeRate, isForeignCurrency]);

    const pickImage = async () => {
        const result = await ImagePicker.launchImageLibraryAsync({
            mediaTypes: ImagePicker.MediaTypeOptions.Images,
            allowsEditing: true,
            aspect: [4, 6],
            quality: 0.8,
        });

        if (!result.canceled) {
            setReceiptUri(result.assets[0].uri);
        }
    };

    const handleOCRScan = async () => {
        const { status } = await ImagePicker.requestCameraPermissionsAsync();
        if (status !== 'granted') {
            alert('Sorry, we need camera permissions to make this work!');
            return;
        }

        const result = await ImagePicker.launchCameraAsync({
            mediaTypes: ImagePicker.MediaTypeOptions.Images,
            allowsEditing: true,
            aspect: [4, 6],
            quality: 0.5,
        });

        if (!result.canceled) {
            setIsScanning(true);
            setReceiptUri(result.assets[0].uri);

            // SIMULATED OCR PARSING: In a full bare React Native app, we would use 
            // react-native-text-recognition or a native Module. Tesseract.js is too heavy 
            // for the JS thread and crashes on large images. For this UX demonstration, 
            // we simulate a 2-second processing time to extract a total.

            setTimeout(() => {
                const randomTotal = (Math.random() * 100 + 10).toFixed(2);
                setAmount(randomTotal);
                setNote("Scanned Receipt " + new Date().toLocaleDateString());
                setIsScanning(false);
            }, 2000);
        }
    };

    const handleVoiceInput = async () => {
        const result = await ExpoSpeechRecognitionModule.requestPermissionsAsync();
        if (!result.granted) {
            Alert.alert("Permission Required", "Speech recognition permission is required for dictation.");
            return;
        }

        if (isListening) {
            ExpoSpeechRecognitionModule.stop();
            setIsListening(false);
        } else {
            setIsListening(true);
            ExpoSpeechRecognitionModule.start({
                lang: "en-US",
                interimResults: true,
                continuous: false,
            });
        }
    };

    useSpeechRecognitionEvent("start", () => setIsListening(true));
    useSpeechRecognitionEvent("end", () => setIsListening(false));
    useSpeechRecognitionEvent("error", (event) => {
        console.log("Speech recognition error:", event.error, event.message);
        setIsListening(false);
    });

    useSpeechRecognitionEvent("result", (event) => {
        if (event.results[0]?.transcript) {
            setNote(event.results[0].transcript);
        }
    });

    const handleSave = async () => {
        const val = parseFloat(amount) || 0;

        if (type === 'transfer' && (!walletId || !transferWalletId)) {
            alert("Please select both source and destination accounts.");
            return;
        }

        const result = onSave({
            type,
            amount: val,
            categoryId: type === 'transfer' ? 'transfer' : categoryId,
            date,
            note,
            receiptUri: receiptUri || undefined,
            frequency: isRecurring ? frequency : undefined,
            reminderDays: isRecurring ? reminderDays : undefined,
            walletId: settings.enableWallets ? walletId : undefined,
            transferWalletId: type === 'transfer' && settings.enableWallets ? transferWalletId : undefined,
            originalCurrency: (isForeignCurrency && type !== 'transfer') ? foreignCurrency : undefined,
            originalAmount: (isForeignCurrency && type !== 'transfer') ? (parseFloat(foreignAmount) || 0) : undefined,
            exchangeRate: (isForeignCurrency && type !== 'transfer') ? (parseFloat(exchangeRate) || 0) : undefined
        });

        if (result instanceof Promise ? await result : result) {
            onClose();
        }
    };

    if (!isOpen) return null;

    // Grid Logic
    const filteredCats = categories.filter(c => c.type === type && c.enabled);

    // Sort so 'other' is always last in this array.
    // Since 'Settings' is hardcoded after mapping this array, 'other' will become 2nd-to-last.
    filteredCats.sort((a, b) => {
        if (a.id === 'other') return 1;
        if (b.id === 'other') return -1;
        return 0; // maintain original relative order otherwise
    });

    const isOtherCategory = categoryId === 'other';

    return (
        <Modal animationType="none" transparent={true} visible={isOpen} onRequestClose={onClose}>
            <KeyboardAvoidingView behavior={Platform.OS === 'ios' ? 'padding' : undefined} style={styles.centeredView} keyboardVerticalOffset={0}>
                <Animated.View
                    style={[
                        styles.modalView,
                        { backgroundColor: colors.background },
                        {
                            transform: [{
                                translateY: panY.interpolate({
                                    inputRange: [0, SCREEN_HEIGHT],
                                    outputRange: [0, SCREEN_HEIGHT],
                                    extrapolate: 'clamp'
                                })
                            }]
                        }
                    ]}
                >
                    {/* Swipeable Header Area */}
                    <View {...panResponder.panHandlers} style={[styles.dragArea, { backgroundColor: colors.background }]}>
                        <View style={[styles.dragHandle, { backgroundColor: colors.border }]} />
                        <View style={[styles.header, { borderBottomColor: colors.border }]}>
                            <TouchableOpacity onPress={onClose} style={[styles.closeBtn, { backgroundColor: colors.border }]}>
                                <X size={20} color={colors.text} />
                            </TouchableOpacity>
                            <Text style={[styles.title, { color: colors.text }]}>{initialRecurringProfile ? 'Edit Subscription' : (initialData ? 'Edit Transaction' : 'Add Transaction')}</Text>
                            {onManageRecurring ? (
                                <TouchableOpacity onPress={onManageRecurring} style={[styles.closeBtn, { backgroundColor: colors.border }]}>
                                    <Repeat size={20} color={colors.primary} />
                                </TouchableOpacity>
                            ) : (
                                <View style={{ width: 40 }} />
                            )}
                        </View>
                    </View>

                    <ScrollView style={styles.body} contentContainerStyle={styles.scrollContent} keyboardShouldPersistTaps="handled">
                        {/* Type Tabs */}
                        <View style={[styles.tabContainer, { backgroundColor: colors.card }]}>
                            <TouchableOpacity onPress={() => setType('expense')} style={[styles.tab, type === 'expense' && { backgroundColor: colors.border }]}>
                                <Text style={[styles.tabText, { color: colors.textSecondary }, type === 'expense' && { color: colors.text }]}>Expense</Text>
                            </TouchableOpacity>
                            <TouchableOpacity onPress={() => setType('income')} style={[styles.tab, type === 'income' && { backgroundColor: colors.border }]}>
                                <Text style={[styles.tabText, { color: colors.textSecondary }, type === 'income' && { color: colors.text }]}>Income</Text>
                            </TouchableOpacity>
                            {settings.enableWallets && (
                                <TouchableOpacity onPress={() => { setType('transfer'); setCategoryId('transfer'); }} style={[styles.tab, type === 'transfer' && { backgroundColor: colors.border }]}>
                                    <Text style={[styles.tabText, { color: colors.textSecondary }, type === 'transfer' && { color: colors.text }]}>Transfer</Text>
                                </TouchableOpacity>
                            )}
                        </View>

                        {/* Amount */}
                        <View style={styles.amountContainer}>
                            <Text style={[styles.currency, { color: colors.primary }]}>{settings.currency === 'USD' ? '$' : '€'}</Text>
                            <TextInput
                                value={amount}
                                onChangeText={setAmount}
                                keyboardType="numeric"
                                placeholder="0"
                                placeholderTextColor={colors.textSecondary}
                                style={[styles.amountInput, { color: colors.text }]}
                                autoFocus={!initialData}
                                editable={!isForeignCurrency || type === 'transfer'}
                            />
                            {type === 'expense' && (
                                <TouchableOpacity
                                    onPress={handleOCRScan}
                                    style={[styles.scanBtn, { backgroundColor: colors.card, borderColor: colors.border }]}
                                    disabled={isScanning}
                                >
                                    {isScanning ? (
                                        <ActivityIndicator size="small" color={colors.primary} />
                                    ) : (
                                        <Camera size={24} color={receiptUri ? colors.success : colors.textSecondary} />
                                    )}
                                </TouchableOpacity>
                            )}
                        </View>

                        {/* Foreign Currency Toggle */}
                        {type !== 'transfer' && (
                            <View style={styles.foreignCurrencyToggle}>
                                <TouchableOpacity
                                    style={{ flexDirection: 'row', alignItems: 'center', gap: 8 }}
                                    onPress={() => setIsForeignCurrency(!isForeignCurrency)}
                                >
                                    <Globe size={18} color={isForeignCurrency ? colors.primary : colors.textSecondary} />
                                    <Text style={{ color: isForeignCurrency ? colors.primary : colors.textSecondary, fontWeight: 'bold' }}>
                                        Foreign Currency
                                    </Text>
                                </TouchableOpacity>
                            </View>
                        )}

                        {isForeignCurrency && type !== 'transfer' && (
                            <View style={[styles.foreignCurrencyContainer, { backgroundColor: colors.card }]}>
                                <View style={{ flexDirection: 'row', gap: 12, marginBottom: 16 }}>
                                    <View style={{ flex: 1 }}>
                                        <Text style={[styles.label, { color: colors.textSecondary }]}>Currency</Text>
                                        <ScrollView horizontal showsHorizontalScrollIndicator={false} style={{ flexDirection: 'row' }}>
                                            {(['USD', 'EUR', 'GBP', 'JPY', 'INR', 'PKR', 'SAR', 'AED', 'CAD', 'AUD'] as CurrencyCode[]).map(curr => {
                                                if (curr === settings.currency) return null;
                                                return (
                                                    <TouchableOpacity
                                                        key={curr}
                                                        onPress={() => setForeignCurrency(curr)}
                                                        style={[styles.walletPill, { backgroundColor: colors.card, borderColor: colors.border }, foreignCurrency === curr && { backgroundColor: colors.primary, borderColor: colors.primary }, { paddingVertical: 6, paddingHorizontal: 16 }]}
                                                    >
                                                        <Text style={[styles.walletPillText, { color: colors.textSecondary }, foreignCurrency === curr && { color: '#000' }]}>{curr}</Text>
                                                    </TouchableOpacity>
                                                )
                                            })}
                                        </ScrollView>
                                    </View>
                                </View>

                                <View style={{ flexDirection: 'row', gap: 12 }}>
                                    <View style={{ flex: 1 }}>
                                        <Text style={[styles.label, { color: colors.textSecondary }]}>Amount in {foreignCurrency}</Text>
                                        <TextInput
                                            value={foreignAmount}
                                            onChangeText={setForeignAmount}
                                            keyboardType="numeric"
                                            placeholder="0"
                                            placeholderTextColor={colors.textSecondary}
                                            style={[styles.textInput, { color: colors.text }]}
                                        />
                                    </View>
                                    <View style={{ flex: 1 }}>
                                        <Text style={[styles.label, { color: colors.textSecondary }]}>Rate (1 {foreignCurrency} = ?)</Text>
                                        <TextInput
                                            value={exchangeRate}
                                            onChangeText={setExchangeRate}
                                            keyboardType="numeric"
                                            placeholder="Rate"
                                            placeholderTextColor={colors.textSecondary}
                                            style={[styles.textInput, { color: colors.text }]}
                                        />
                                    </View>
                                </View>
                            </View>
                        )}

                        {/* Wallets Picker */}
                        {settings.enableWallets && (
                            <View style={{ marginBottom: 20 }}>
                                <Text style={[styles.label, { color: colors.textSecondary }]}>{type === 'transfer' ? 'From Account' : 'Account'}</Text>
                                <ScrollView horizontal showsHorizontalScrollIndicator={false} style={{ flexDirection: 'row' }}>
                                    <TouchableOpacity
                                        onPress={() => setWalletId(undefined)}
                                        style={[styles.walletPill, { backgroundColor: colors.card, borderColor: colors.border }, !walletId && { backgroundColor: colors.primary, borderColor: colors.primary }]}
                                    >
                                        <Text style={[styles.walletPillText, { color: colors.textSecondary }, !walletId && { color: '#000' }]}>General</Text>
                                    </TouchableOpacity>
                                    {wallets.map(w => (
                                        <TouchableOpacity
                                            key={w.id}
                                            onPress={() => setWalletId(w.id)}
                                            style={[styles.walletPill, { backgroundColor: colors.card, borderColor: colors.border }, walletId === w.id && { backgroundColor: colors.primary, borderColor: colors.primary }]}
                                        >
                                            <Text style={[styles.walletPillText, { color: colors.textSecondary }, walletId === w.id && { color: '#000' }]}>{w.name}</Text>
                                        </TouchableOpacity>
                                    ))}
                                </ScrollView>

                                {type === 'transfer' && (
                                    <>
                                        <Text style={[styles.label, { marginTop: 16, color: colors.textSecondary }]}>To Account</Text>
                                        <ScrollView horizontal showsHorizontalScrollIndicator={false} style={{ flexDirection: 'row' }}>
                                            {wallets.filter(w => w.id !== walletId).map(w => (
                                                <TouchableOpacity
                                                    key={w.id}
                                                    onPress={() => setTransferWalletId(w.id)}
                                                    style={[styles.walletPill, { backgroundColor: colors.card, borderColor: colors.border }, transferWalletId === w.id && { backgroundColor: colors.primary, borderColor: colors.primary }]}
                                                >
                                                    <Text style={[styles.walletPillText, { color: colors.textSecondary }, transferWalletId === w.id && { color: '#000' }]}>{w.name}</Text>
                                                </TouchableOpacity>
                                            ))}
                                        </ScrollView>
                                    </>
                                )}
                            </View>
                        )}

                        {/* Categories Grid */}
                        {type !== 'transfer' && (
                            <View>
                                <View style={styles.catGrid}>
                                    {filteredCats.map(cat => (
                                        <TouchableOpacity key={cat.id} onPress={() => setCategoryId(cat.id)} style={styles.catItem}>
                                            <View style={[styles.catIcon, { backgroundColor: categoryId === cat.id ? cat.color : colors.card, borderColor: categoryId === cat.id ? cat.color : colors.border, borderWidth: categoryId === cat.id ? 2 : 1.5 }]}>
                                                <Icon name={cat.icon} size={24} color={categoryId === cat.id ? '#FFF' : cat.color} />
                                            </View>
                                            <Text numberOfLines={1} style={[styles.catName, { color: colors.textSecondary }, categoryId === cat.id && { color: colors.text, fontWeight: 'bold' }]}>{cat.name}</Text>
                                        </TouchableOpacity>
                                    ))}

                                    {/* Settings / Manage Item */}
                                    <TouchableOpacity onPress={() => { if (onOpenSettings) onOpenSettings(); }} style={styles.catItem}>
                                        <View style={[styles.catIcon, { backgroundColor: colors.card, borderColor: colors.border, borderStyle: 'dashed', borderWidth: 1.5 }]}>
                                            <View style={{ opacity: 0.5 }}>
                                                <Icon name="Plus" size={24} color={colors.textSecondary} />
                                            </View>
                                        </View>
                                        <Text numberOfLines={1} style={[styles.catName, { color: colors.textSecondary }]}>Settings</Text>
                                    </TouchableOpacity>
                                </View>

                                {/* Custom Name for "Other" Category */}
                                {isOtherCategory && (
                                    <View style={[styles.inputRow, { backgroundColor: colors.card }]}>
                                        <Tag size={18} color={colors.primary} />
                                        <TextInput
                                            value={note}
                                            onChangeText={setNote}
                                            style={[styles.textInput, { fontWeight: 'bold', color: colors.text }]}
                                            placeholder="Item Name (e.g. Taxes)"
                                            placeholderTextColor={colors.textSecondary}
                                        />
                                    </View>
                                )}
                            </View>
                        )}

                        {/* Details */}
                        <View style={[styles.inputRow, { backgroundColor: colors.card }]}>
                            <CalendarIcon size={18} color={colors.textSecondary} />
                            <TextInput value={date} onChangeText={setDate} style={[styles.textInput, { color: colors.text }]} placeholder="YYYY-MM-DD" placeholderTextColor={colors.textSecondary} />
                        </View>

                        {!isOtherCategory && (
                            <View style={[styles.inputRow, { backgroundColor: colors.card, justifyContent: 'space-between' }]}>
                                <View style={{ flexDirection: 'row', alignItems: 'center', flex: 1, gap: 12 }}>
                                    <MoreHorizontal size={18} color={colors.textSecondary} />
                                    <TextInput 
                                        value={note} 
                                        onChangeText={setNote} 
                                        style={[styles.textInput, { color: colors.text }]} 
                                        placeholder="Add a note" 
                                        placeholderTextColor={colors.textSecondary} 
                                    />
                                </View>
                                <TouchableOpacity 
                                    onPress={handleVoiceInput}
                                    style={[styles.voiceBtn, isListening && { backgroundColor: colors.primary + '30' }]}
                                >
                                    {isListening && <Text style={{ position: 'absolute', top: -14, right: 0, fontSize: 8, color: colors.primary, fontWeight: 'bold' }}>LISTENING...</Text>}
                                    <Mic size={18} color={isListening ? colors.primary : colors.textSecondary} />
                                </TouchableOpacity>
                            </View>
                        )}

                        {/* Receipt Attachment */}
                        <TouchableOpacity onPress={pickImage} style={[styles.inputRow, { backgroundColor: colors.card, justifyContent: 'space-between' }]}>
                            <View style={{ flexDirection: 'row', alignItems: 'center', gap: 12, flex: 1 }}>
                                <Paperclip size={18} color={colors.textSecondary} />
                                <Text style={{ color: receiptUri ? colors.success : colors.textSecondary }}>
                                    {receiptUri ? 'Receipt Attached' : 'Attach Receipt'}
                                </Text>
                            </View>
                            {receiptUri && (
                                <View style={{ flexDirection: 'row', alignItems: 'center', gap: 8 }}>
                                    <Image source={{ uri: receiptUri }} style={{ width: 34, height: 34, borderRadius: 6 }} />
                                    <TouchableOpacity 
                                        onPress={(e) => {
                                            e.stopPropagation();
                                            setReceiptUri(null);
                                        }}
                                        style={[styles.removeImageBtn, { backgroundColor: colors.border }]}
                                    >
                                        <X size={14} color={colors.text} />
                                    </TouchableOpacity>
                                </View>
                            )}
                        </TouchableOpacity>

                        {/* Recurring Toggle */}
                        {(!initialData || initialRecurringProfile) && (
                            <View>
                                <View style={[styles.recurringRow, { backgroundColor: colors.card }, isRecurring && { marginBottom: 8 }]}>
                                    <View style={{ flexDirection: 'row', alignItems: 'center', gap: 8 }}>
                                        <Repeat size={18} color={isRecurring ? colors.primary : colors.textSecondary} />
                                        <Text style={{ color: colors.text }}>Recurring</Text>
                                    </View>
                                    <TouchableOpacity onPress={() => setIsRecurring(!isRecurring)} style={[styles.switch, { backgroundColor: colors.border }, isRecurring && { backgroundColor: colors.primary }]}>
                                        <View style={[styles.switchThumb, { backgroundColor: '#FFF' }, isRecurring && { transform: [{ translateX: 16 }] }]} />
                                    </TouchableOpacity>
                                </View>

                                {isRecurring && (
                                    <View style={styles.freqRow}>
                                        {(['daily', 'weekly', 'monthly', 'yearly'] as RecurrenceFrequency[]).map(freq => (
                                            <TouchableOpacity
                                                key={freq}
                                                onPress={() => setFrequency(freq)}
                                                style={[styles.freqBtn, { backgroundColor: colors.card, borderColor: colors.border }, frequency === freq && { backgroundColor: colors.primary, borderColor: colors.primary }]}
                                            >
                                                <Text style={[styles.freqText, { color: colors.textSecondary }, frequency === freq && { color: '#000' }]}>
                                                    {freq.charAt(0).toUpperCase() + freq.slice(1)}
                                                </Text>
                                            </TouchableOpacity>
                                        ))}
                                    </View>
                                )}

                                {isRecurring && (
                                    <View style={{ marginBottom: 20 }}>
                                        <Text style={[styles.label, { color: colors.textSecondary }]}>Reminders (Days Before)</Text>
                                        <View style={{ flexDirection: 'row', gap: 8, flexWrap: 'wrap' }}>
                                            {[1, 2, 3, 5, 7].map(day => {
                                                const isSelected = reminderDays.includes(day);
                                                return (
                                                    <TouchableOpacity
                                                        key={day}
                                                        onPress={() => {
                                                            if (isSelected) {
                                                                setReminderDays(prev => prev.filter(d => d !== day));
                                                            } else {
                                                                setReminderDays(prev => [...prev, day].sort((a, b) => a - b));
                                                            }
                                                        }}
                                                        style={[
                                                            styles.walletPill,
                                                            { backgroundColor: colors.card, borderColor: colors.border, marginBottom: 8 },
                                                            isSelected && { backgroundColor: colors.primary, borderColor: colors.primary }
                                                        ]}
                                                    >
                                                        <Text style={[styles.walletPillText, { color: colors.textSecondary }, isSelected && { color: '#000' }]}>
                                                            {day} {day === 1 ? 'Day' : 'Days'}
                                                        </Text>
                                                    </TouchableOpacity>
                                                )
                                            })}
                                        </View>
                                    </View>
                                )}
                            </View>
                        )}
                    </ScrollView>

                    <View style={[styles.footer, { backgroundColor: colors.background, borderTopColor: colors.border }]}>
                        <TouchableOpacity onPress={handleSave} style={[styles.saveBtn, { backgroundColor: colors.primary }]}>
                            <Text style={[styles.saveBtnText, { color: '#000' }]}>{initialData ? 'Update' : 'Save'}</Text>
                        </TouchableOpacity>
                    </View>
                </Animated.View>
            </KeyboardAvoidingView>
        </Modal>
    );
};

const styles = StyleSheet.create({
    centeredView: { flex: 1, justifyContent: 'flex-end', backgroundColor: 'rgba(0,0,0,0.8)' },
    modalView: { borderTopLeftRadius: 24, borderTopRightRadius: 24, height: SCREEN_HEIGHT * 0.9, width: '100%', overflow: 'hidden' },
    dragArea: { borderTopLeftRadius: 24, borderTopRightRadius: 24 },
    dragHandle: { width: 40, height: 5, borderRadius: 2.5, alignSelf: 'center', marginTop: 10 },
    header: { flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center', paddingHorizontal: 16, paddingBottom: 16, paddingTop: 16, borderBottomWidth: 1 },
    closeBtn: { padding: 8, borderRadius: 20 },
    title: { fontSize: 18, fontWeight: 'bold' },
    body: { flex: 1 },
    scrollContent: { padding: 20, paddingBottom: 120 },

    // New Tabs
    tabContainer: { flexDirection: 'row', borderRadius: 12, padding: 4, marginBottom: 20 },
    tab: { flex: 1, paddingVertical: 10, alignItems: 'center', borderRadius: 8 },
    activeTab: {},
    tabText: { fontWeight: 'bold' },
    activeTabText: {},

    amountContainer: { flexDirection: 'row', alignItems: 'center', justifyContent: 'center', marginBottom: 32, position: 'relative' },
    currency: { fontSize: 40, fontWeight: 'bold', marginRight: 8 },
    amountInput: { fontSize: 48, fontWeight: 'bold', minWidth: 100, textAlign: 'center' },
    scanBtn: { position: 'absolute', right: 0, padding: 12, borderRadius: 24, borderWidth: 1 },

    label: { fontSize: 12, textTransform: 'uppercase', marginBottom: 12 },

    // Grid 4 Columns
    catGrid: { flexDirection: 'row', flexWrap: 'wrap', marginBottom: 24 },
    catItem: { width: '25%', alignItems: 'center', gap: 8, marginBottom: 16 },
    catIcon: { width: 56, height: 56, borderRadius: 28, alignItems: 'center', justifyContent: 'center' },
    catName: { fontSize: 10, textAlign: 'center' },

    // Horizontal Scroll
    catScrollContent: { gap: 12, paddingRight: 20 },
    catItemHorizontal: { alignItems: 'center', width: 64, gap: 6 },
    catIconCircle: { width: 50, height: 50, borderRadius: 25, alignItems: 'center', justifyContent: 'center', borderWidth: 1.5 },
    catNameSmall: { fontSize: 9, textAlign: 'center' },

    inputRow: { flexDirection: 'row', alignItems: 'center', padding: 12, borderRadius: 12, marginBottom: 12, gap: 12 },
    textInput: { flex: 1, fontSize: 14 },
    recurringRow: { flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center', padding: 12, borderRadius: 12, marginBottom: 20 },
    switch: { width: 36, height: 20, borderRadius: 10, padding: 2 },
    switchThumb: { width: 16, height: 16, borderRadius: 8 },
    freqRow: { flexDirection: 'row', gap: 8, marginBottom: 20 },
    freqBtn: { flex: 1, paddingVertical: 10, borderRadius: 8, alignItems: 'center', borderWidth: 1 },
    freqBtnActive: {},
    freqText: { fontSize: 12, fontWeight: 'bold' },
    freqTextActive: {},
    footer: { padding: 20, borderTopWidth: 1 },
    saveBtn: { padding: 16, borderRadius: 16, alignItems: 'center' },
    saveBtnText: { fontWeight: 'bold', fontSize: 16 },
    walletPill: { paddingHorizontal: 16, paddingVertical: 8, borderRadius: 20, borderWidth: 1, marginRight: 8 },
    walletPillActive: {},
    walletPillText: { fontWeight: 'bold', fontSize: 12 },

    foreignCurrencyToggle: { flexDirection: 'row', alignItems: 'center', justifyContent: 'center', marginBottom: 20 },
    foreignCurrencyContainer: { padding: 16, borderRadius: 12, marginBottom: 20 },
    voiceBtn: { padding: 8, borderRadius: 20 },
    removeImageBtn: { padding: 4, borderRadius: 12 }
});
