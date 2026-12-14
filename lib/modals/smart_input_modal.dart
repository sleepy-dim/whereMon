import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../services/groq_assistant_service.dart';
import '../services/smart_parser.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

Future<void> showSmartInputModal({
  required BuildContext context,
  required ValueChanged<SmartParseResult> onParsedTransaction,
  required AppPalette palette,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _SmartInputSheet(
      onParsedTransaction: onParsedTransaction,
      palette: palette,
    ),
  );
}

class _SmartInputSheet extends StatefulWidget {
  final ValueChanged<SmartParseResult> onParsedTransaction;
  final AppPalette palette;

  const _SmartInputSheet({
    required this.onParsedTransaction,
    required this.palette,
  });

  @override
  State<_SmartInputSheet> createState() => _SmartInputSheetState();
}

class _SmartInputSheetState extends State<_SmartInputSheet> {
  final _controller = TextEditingController();
  final SpeechToText _speech = SpeechToText();
  bool _isListening = false;
  bool _isProcessing = false;

  @override
  void dispose() {
    _controller.dispose();
    _speech.stop();
    super.dispose();
  }

  Future<void> _toggleVoice() async {
    if (_isListening) {
      await _speech.stop();
      setState(() => _isListening = false);
      if (_controller.text.trim().isNotEmpty) {
        await _process();
      }
      return;
    }

    final available = await _speech.initialize(
      onStatus: (status) {
        if (status == 'done' || status == 'notListening') {
          if (mounted) {
            setState(() => _isListening = false);
          }
        }
      },
      onError: (_) {
        if (mounted) {
          setState(() => _isListening = false);
        }
      },
    );

    if (!available) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Speech recognition is not available on this device.'),
        ),
      );
      return;
    }

    setState(() => _isListening = true);
    await _speech.listen(
      onResult: (result) {
        if (!mounted) return;
        setState(() {
          _controller.text = result.recognizedWords;
        });
      },
      listenOptions: SpeechListenOptions(localeId: 'en_US'),
    );
  }

  Future<void> _process() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _isProcessing) return;
    final state = context.read<AppState>();
    setState(() => _isProcessing = true);
    try {
      final parsedInput = parseSmartInput(
        text,
        categories: state.categories,
      );
      SmartParseResult? parsed;
      if (state.settings.enableGroqAssistant && parsedInput.isQuery) {
        state.addSmartUserMessage(text);
        try {
          final answer = await GroqAssistantService.instance.answer(
            question: text,
            financialContext: state.groqFinancialContext(),
          );
          state.addSmartAssistantMessage(answer);
        } on GroqAssistantException catch (error) {
          debugPrint('Groq assistant request failed: ${error.message}');
          parsed = state.processSmartResult(
            text,
            parsedInput,
            userMessageAlreadyAdded: true,
          );
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Groq AI unavailable; answered locally.'),
              ),
            );
          }
        }
      } else {
        parsed = state.processSmartResult(text, parsedInput);
      }
      _controller.clear();
      if (mounted) setState(() {});
      if (parsed != null) {
        await Future<void>.delayed(const Duration(milliseconds: 600));
        if (!mounted) return;
        Navigator.of(context).pop();
        widget.onParsedTransaction(parsed);
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final messages = state.smartMessages;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      height: MediaQuery.of(context).size.height * 0.78,
      padding: EdgeInsets.only(bottom: bottomInset),
      decoration: BoxDecoration(
        color: widget.palette.background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      LucideIcons.wand2,
                      size: 20,
                      color: widget.palette.primary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Money Assistant',
                      style: TextStyle(
                        color: widget.palette.text,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: widget.palette.border,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      LucideIcons.x,
                      size: 20,
                      color: widget.palette.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: messages.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            LucideIcons.wand2,
                            size: 40,
                            color: widget.palette.primary.withValues(
                              alpha: 0.5,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Ask about your spending, set an expense budget, or prepare a transaction. Local commands stay on this device. Groq sharing is optional in Settings.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: widget.palette.textSecondary,
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            '"What did I spend money on?"\n"Set food budget to 500"\n"Coffee 25"',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: widget.palette.textSecondary.withValues(
                                alpha: 0.75,
                              ),
                              fontSize: 14,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      itemCount: messages.length,
                      itemBuilder: (_, idx) {
                        final msg = messages[idx];
                        return Align(
                          alignment: msg.isUser
                              ? Alignment.centerRight
                              : Alignment.centerLeft,
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(14),
                            constraints: BoxConstraints(
                              maxWidth:
                                  MediaQuery.of(context).size.width * 0.78,
                            ),
                            decoration: BoxDecoration(
                              color: msg.isUser
                                  ? widget.palette.primary
                                  : widget.palette.card,
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Text(
                              msg.text,
                              style: TextStyle(
                                color: msg.isUser
                                    ? Colors.black
                                    : widget.palette.text,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: widget.palette.card,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      onChanged: (_) {
                        setState(() {});
                      },
                      maxLines: 3,
                      minLines: 1,
                      style: TextStyle(
                        color: widget.palette.text,
                        fontSize: 16,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Ask or tell me what to do...',
                        hintStyle: TextStyle(
                          color: widget.palette.textSecondary,
                        ),
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _toggleVoice,
                    style: IconButton.styleFrom(
                      backgroundColor: _isListening
                          ? widget.palette.primary.withValues(alpha: 0.25)
                          : Colors.transparent,
                    ),
                    icon: Icon(
                      LucideIcons.mic,
                      color: _isListening
                          ? widget.palette.primary
                          : widget.palette.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _controller.text.trim().isNotEmpty && !_isProcessing
                    ? _process
                    : null,
                icon: const Icon(LucideIcons.arrowRight, color: Colors.black),
                label: const Text(
                  'Send',
                  style: TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: widget.palette.primary,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
