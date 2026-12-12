import { 
    Activity, 
    ArrowRight, 
    Bell, 
    Calendar, 
    CheckCircle2, 
    CreditCard, 
    HelpCircle, 
    LayoutGrid, 
    PieChart, 
    Plus, 
    Settings, 
    Target, 
    Zap,
    ChevronLeft,
    ChevronRight,
    X
} from 'lucide-react-native';
import React, { useRef, useState } from 'react';
import { 
    Dimensions, 
    FlatList, 
    Modal, 
    SafeAreaView, 
    StyleSheet, 
    Text, 
    TouchableOpacity, 
    View,
    Animated
} from 'react-native';
import { Colors, useTheme } from '../theme';

const { width, height } = Dimensions.get('window');

interface OnboardingStep {
    id: string;
    title: string;
    description: string;
    icon: React.ReactNode;
    color: string;
}

export const OnboardingGuide = ({
    isVisible,
    onFinish,
    onSkip
}: {
    isVisible: boolean;
    onFinish: () => void;
    onSkip: () => void;
}) => {
    const theme = useTheme();
    const colors = Colors[theme];
    const [currentIndex, setCurrentIndex] = useState(0);
    const flatListRef = useRef<FlatList>(null);
    const scrollX = useRef(new Animated.Value(0)).current;

    const steps: OnboardingStep[] = [
        {
            id: 'welcome',
            title: 'Welcome to Where Money',
            description: 'The ultimate tool for financial clarity. We\'ll help you track every dollar, reach your goals, and master your spending habits with premium features.',
            icon: <Activity size={80} color={colors.primary} />,
            color: colors.primary
        },
        {
            id: 'transactions',
            title: 'Precision Tracking',
            description: 'Log Expenses, Income, or Transfers with a single tap. Attach high-quality receipt photos to your records for stress-free record keeping.',
            icon: <Plus size={80} color="#ff6b6b" />,
            color: "#ff6b6b"
        },
        {
            id: 'categories',
            title: 'Custom Categories',
            description: 'Personalize your experience by adding custom categories. Choose from 100+ icons and vibrant colors to match your lifestyle in the Categories tab.',
            icon: <LayoutGrid size={80} color="#4ecdc4" />,
            color: "#4ecdc4"
        },
        {
            id: 'budgets',
            title: 'Adaptive Budgets',
            description: 'Set monthly limits for any category. Get notified instantly when you hit 50%, 75%, and 90% of your budget to stay on track.',
            icon: <PieChart size={80} color="#ffd700" />,
            color: "#ffd700"
        },
        {
            id: 'recurring',
            title: 'Recurring Automation',
            description: 'Stop logging the same bills every month. Set up Recurring Profiles for rent, subscriptions, or salary, and let us handle the rest.',
            icon: <Calendar size={80} color="#a29bfe" />,
            color: "#a29bfe"
        },
        {
            id: 'calendar',
            title: 'Interactive Heat-Map',
            description: 'Visualize your spending intensity over time. Tap any day on the Calendar to see a detailed breakdown of that day\'s transactions.',
            icon: <Calendar size={80} color="#6c5ce7" />,
            color: "#6c5ce7"
        },
        {
            id: 'split-bill',
            title: 'Smart Bill Splitting',
            description: 'Easily divide costs with friends. Tap the "Divide" icon, assign shares, and automatically add balances to the Debt Tracker.',
            icon: <ArrowRight size={80} color="#fd79a8" />,
            color: "#fd79a8"
        },
        {
            id: 'wallets-assets',
            title: 'Accounts & Portfolio',
            description: 'Manage multiple Wallets (Cash, Bank, Credit) and track Assets like Stocks, Crypto, or Gold for a complete net worth overview.',
            icon: <CreditCard size={80} color="#fab1a0" />,
            color: "#fab1a0"
        },
        {
            id: 'goals',
            title: 'Financial Goals',
            description: 'Visual target tracking for your dreams. Save for a house, car, or trip and watch your progress bars fill up automatically.',
            icon: <Target size={80} color="#55efc4" />,
            color: "#55efc4"
        },
        {
            id: 'smart-input',
            title: 'AI Dictation & Smart Input',
            description: 'Speed up your logging. Speak or type natural phrases like "Dinner 45 yesterday" and let our AI parser do the heavy lifting.',
            icon: <Zap size={80} color="#81ecec" />,
            color: "#81ecec"
        },
        {
            id: 'reports',
            title: 'Pro Reports & Exports',
            description: 'Generate stunning PDF reports of your financial health or export your data to CSV for external analysis anytime.',
            icon: <ArrowRight size={80} color="#74b9ff" />,
            color: "#74b9ff"
        },
        {
            id: 'notifications',
            title: 'Real-time Alerts',
            description: 'Enable Persistent Notifications to see your daily balance and add quick transactions directly from your status bar.',
            icon: <Bell size={80} color="#a29bfe" />,
            color: "#a29bfe"
        },
        {
            id: 'ready',
            title: 'You\'re Ready!',
            description: 'Explore the settings to customize your currency and theme. This guide is always available in the Help section.',
            icon: <CheckCircle2 size={100} color={colors.primary} />,
            color: colors.primary
        }
    ];

    const handleNext = () => {
        if (currentIndex < steps.length - 1) {
            flatListRef.current?.scrollToIndex({ index: currentIndex + 1 });
        } else {
            onFinish();
        }
    };

    const handleBack = () => {
        if (currentIndex > 0) {
            flatListRef.current?.scrollToIndex({ index: currentIndex - 1 });
        }
    };

    const onViewableItemsChanged = useRef(({ viewableItems }: any) => {
        if (viewableItems.length > 0) {
            setCurrentIndex(viewableItems[0].index);
        }
    }).current;

    const renderStep = ({ item }: { item: OnboardingStep }) => (
        <View style={styles.stepContainer}>
            <View style={styles.iconContainer}>
                {item.icon}
            </View>
            <Text style={[styles.title, { color: colors.text }]}>{item.title}</Text>
            <Text style={[styles.description, { color: colors.textSecondary }]}>{item.description}</Text>
        </View>
    );

    return (
        <Modal visible={isVisible} animationType="fade" transparent={false}>
            <SafeAreaView style={[styles.container, { backgroundColor: colors.background }]}>
                <View style={styles.header}>
                    <TouchableOpacity onPress={onSkip} style={styles.skipButton}>
                        <Text style={[styles.skipText, { color: colors.textSecondary }]}>Skip</Text>
                    </TouchableOpacity>
                    
                    <View style={styles.pagination}>
                        {steps.map((_, index) => {
                            const inputRange = [(index - 1) * width, index * width, (index + 1) * width];
                            const dotWidth = scrollX.interpolate({
                                inputRange,
                                outputRange: [8, 20, 8],
                                extrapolate: 'clamp'
                            });
                            const opacity = scrollX.interpolate({
                                inputRange,
                                outputRange: [0.3, 1, 0.3],
                                extrapolate: 'clamp'
                            });
                            return (
                                <Animated.View 
                                    key={index} 
                                    style={[
                                        styles.dot, 
                                        { 
                                            width: dotWidth, 
                                            opacity, 
                                            backgroundColor: index === currentIndex ? steps[index].color : colors.border 
                                        }
                                    ]} 
                                />
                            );
                        })}
                    </View>
                    
                    <View style={{ width: 40 }} />
                </View>

                <FlatList
                    ref={flatListRef}
                    data={steps}
                    renderItem={renderStep}
                    horizontal
                    pagingEnabled
                    showsHorizontalScrollIndicator={false}
                    onScroll={Animated.event(
                        [{ nativeEvent: { contentOffset: { x: scrollX } } }],
                        { useNativeDriver: false }
                    )}
                    onViewableItemsChanged={onViewableItemsChanged}
                    viewabilityConfig={{ itemVisiblePercentThreshold: 50 }}
                    keyExtractor={(item) => item.id}
                />

                <View style={styles.footer}>
                    {currentIndex > 0 ? (
                        <TouchableOpacity onPress={handleBack} style={[styles.navButton, { borderColor: colors.border, borderWidth: 1 }]}>
                            <ChevronLeft size={24} color={colors.text} />
                        </TouchableOpacity>
                    ) : (
                        <View style={{ width: 56 }} />
                    )}

                    <TouchableOpacity 
                        onPress={handleNext} 
                        style={[styles.nextButton, { backgroundColor: steps[currentIndex].color }]}
                    >
                        <Text style={styles.nextButtonText}>
                            {currentIndex === steps.length - 1 ? 'Get Started' : 'Next'}
                        </Text>
                        {currentIndex < steps.length - 1 && <ChevronRight size={20} color="black" />}
                    </TouchableOpacity>
                </View>
            </SafeAreaView>
        </Modal>
    );
};

const styles = StyleSheet.create({
    container: { flex: 1 },
    header: { 
        flexDirection: 'row', 
        justifyContent: 'space-between', 
        alignItems: 'center', 
        paddingHorizontal: 20,
        paddingVertical: 10,
        height: 60
    },
    skipButton: { padding: 8 },
    skipText: { fontSize: 16, fontWeight: '600' },
    pagination: { flexDirection: 'row', gap: 6 },
    dot: { height: 8, borderRadius: 4 },
    stepContainer: { 
        width: width, 
        justifyContent: 'center', 
        alignItems: 'center', 
        paddingHorizontal: 40 
    },
    iconContainer: { 
        width: 200, 
        height: 200, 
        borderRadius: 100, 
        backgroundColor: 'rgba(255,255,255,0.05)', 
        justifyContent: 'center', 
        alignItems: 'center',
        marginBottom: 40
    },
    title: { fontSize: 28, fontWeight: 'bold', textAlign: 'center', marginBottom: 20 },
    description: { fontSize: 18, textAlign: 'center', lineHeight: 28, opacity: 0.8 },
    footer: { 
        flexDirection: 'row', 
        justifyContent: 'space-between', 
        alignItems: 'center', 
        paddingHorizontal: 30, 
        paddingBottom: 40,
        height: 120
    },
    navButton: { 
        width: 56, 
        height: 56, 
        borderRadius: 28, 
        justifyContent: 'center', 
        alignItems: 'center' 
    },
    nextButton: { 
        flexDirection: 'row',
        alignItems: 'center',
        justifyContent: 'center',
        paddingHorizontal: 30, 
        height: 56, 
        borderRadius: 28,
        gap: 8
    },
    nextButtonText: { color: 'black', fontSize: 18, fontWeight: 'bold' }
});
