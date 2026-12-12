import { ExpoSpeechRecognitionModule, useSpeechRecognitionEvent } from 'expo-speech-recognition';
import { ArrowRight, Mic, Wand2, X } from 'lucide-react-native';
import React, { useCallback, useState } from 'react';
import { Alert, KeyboardAvoidingView, Modal, Platform, ScrollView, StyleSheet, Text, TextInput, TouchableOpacity, View } from 'react-native';
import { parseSmartInput, SmartParseResult } from '../services/SmartParser';
import { Colors, useTheme } from '../theme';

export const SmartInputModal = ({
    isOpen,
    onClose,
    onProcess,
    messages
}: {
    isOpen: boolean,
    onClose: () => void,
    onProcess: (result: SmartParseResult, rawText: string) => void,
    messages: { text: string, isUser: boolean }[]
}) => {
    const theme = useTheme();
    const colors = Colors[theme];
    const [text, setText] = useState('');
    const [isListening, setIsListening] = useState(false);
    const [hasPermission, setHasPermission] = useState(false);

    const handleProcess = () => {
        if (!text.trim()) return;
        const result = parseSmartInput(text);
        onProcess(result, text);
        setText('');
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
    useSpeechRecognitionEvent("end", () => {
        setIsListening(false);
        // Auto-process if text was captured
        if (text.trim()) {
            handleProcess();
        }
    });
    useSpeechRecognitionEvent("error", (event) => {
        console.log("Speech recognition error:", event.error, event.message);
        setIsListening(false);
    });

    useSpeechRecognitionEvent("result", (event) => {
        if (event.results[0]?.transcript) {
            setText(event.results[0].transcript);
        }
    });

    if (!isOpen) return null;

    return (
        <Modal animationType="slide" transparent={true} visible={isOpen} onRequestClose={onClose}>
            <KeyboardAvoidingView behavior={Platform.OS === "ios" ? "padding" : "height"} style={styles.centeredView}>
                <View style={[styles.modalView, { backgroundColor: colors.background }]}>
                    <View style={styles.header}>
                        <View style={{ flexDirection: 'row', alignItems: 'center', gap: 8 }}>
                            <Wand2 size={20} color={colors.primary} />
                            <Text style={[styles.title, { color: colors.text }]}>Smart Add</Text>
                        </View>
                        <TouchableOpacity onPress={onClose} style={[styles.closeBtn, { backgroundColor: colors.border }]}>
                            <X size={20} color={colors.textSecondary} />
                        </TouchableOpacity>
                    </View>

                    <ScrollView style={styles.chatArea} contentContainerStyle={{ paddingBottom: 20 }}>
                        {messages.length === 0 ? (
                            <View style={styles.emptyChat}>
                                <Wand2 size={40} color={colors.primary} style={{ opacity: 0.5, marginBottom: 16 }} />
                                <Text style={[styles.emptyChatText, { color: colors.textSecondary }]}>
                                    Ask about your spending, check your budget, or log a transaction quickly.
                                </Text>
                                <Text style={[styles.emptyChatSub, { color: colors.textSecondary, opacity: 0.7 }]}>
                                    "How much did I spend on food this month?"{'\n'}
                                    "Am I on track?"{'\n'}
                                    "Lunch 25"
                                </Text>
                            </View>
                        ) : (
                            messages.map((msg, idx) => (
                                <View key={idx} style={[styles.messageBubble, msg.isUser ? [styles.userBubble, { backgroundColor: colors.primary }] : [styles.botBubble, { backgroundColor: colors.card }]]}>
                                    <Text style={[styles.messageText, { color: msg.isUser ? '#000' : colors.text }]}>{msg.text}</Text>
                                </View>
                            ))
                        )}
                    </ScrollView>

                    <View style={[styles.inputContainer, { backgroundColor: colors.card }]}>
                        <TextInput
                            style={[styles.input, { color: colors.text }]}
                            value={text}
                            onChangeText={setText}
                            placeholder="Type here..."
                            placeholderTextColor={colors.textSecondary}
                            autoFocus={true}
                            multiline
                            numberOfLines={3}
                        />
                        <TouchableOpacity 
                            onPress={handleVoiceInput}
                            style={[styles.micBtn, isListening && { backgroundColor: colors.primary + '30' }]}
                        >
                            {isListening && <Text style={{ position: 'absolute', top: -25, right: 0, fontSize: 10, color: colors.primary, fontWeight: 'bold', width: 70, textAlign: 'right' }}>TAP TO STOP</Text>}
                            <Mic size={24} color={isListening ? colors.primary : colors.textSecondary} />
                        </TouchableOpacity>
                    </View>

                    <TouchableOpacity
                        style={[styles.processBtn, { backgroundColor: colors.primary }, !text.trim() && styles.disabledBtn]}
                        onPress={handleProcess}
                        disabled={!text.trim()}
                    >
                        <Text style={styles.btnText}>Process</Text>
                        <ArrowRight size={20} color="black" />
                    </TouchableOpacity>
                </View>
            </KeyboardAvoidingView>
        </Modal>
    );
};

const styles = StyleSheet.create({
    centeredView: { flex: 1, justifyContent: 'flex-end', backgroundColor: 'rgba(0,0,0,0.8)' },
    modalView: { borderTopLeftRadius: 24, borderTopRightRadius: 24, padding: 24, paddingBottom: 40 },
    header: { flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center', marginBottom: 20 },
    title: { fontSize: 20, fontWeight: 'bold' },
    closeBtn: { padding: 8, borderRadius: 20 },
    
    chatArea: { flex: 1, marginBottom: 16 },
    emptyChat: { flex: 1, alignItems: 'center', justifyContent: 'center', marginTop: 40, paddingHorizontal: 20 },
    emptyChatText: { fontSize: 16, textAlign: 'center', marginBottom: 16, lineHeight: 24, fontWeight: '500' },
    emptyChatSub: { fontSize: 14, textAlign: 'center', lineHeight: 22 },
    
    messageBubble: { maxWidth: '85%', padding: 14, borderRadius: 18, marginBottom: 12 },
    userBubble: { alignSelf: 'flex-end', borderBottomRightRadius: 4 },
    botBubble: { alignSelf: 'flex-start', borderBottomLeftRadius: 4 },
    messageText: { fontSize: 15, lineHeight: 20 },

    inputContainer: { borderRadius: 16, padding: 16, marginBottom: 20, minHeight: 60, position: 'relative' },
    input: { fontSize: 16, textAlignVertical: 'top', paddingRight: 40 },
    micBtn: { position: 'absolute', bottom: 12, right: 12, padding: 8, borderRadius: 20 },
    processBtn: { borderRadius: 16, padding: 16, flexDirection: 'row', justifyContent: 'center', alignItems: 'center', gap: 8 },
    disabledBtn: { opacity: 0.5 },
    btnText: { color: 'black', fontWeight: 'bold', fontSize: 16 }
});
