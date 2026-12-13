import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../services/firebase_services.dart';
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
  bool _hasVoiceTranscript = false;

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
        await _process(fromVoice: true);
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
          _hasVoiceTranscript = result.recognizedWords.trim().isNotEmpty;
        });
      },
      listenOptions: SpeechListenOptions(localeId: 'en_US'),
    );
  }

  Future<void> _process({bool fromVoice = false}) async {
    final text = _controller.text.trim();
    if (text.isEmpty || _isProcessing) return;
    final state = context.read<AppState>();
    setState(() => _isProcessing = true);
    try {
      final ai = FirebaseVoiceCommandService.instance;
      final result = fromVoice && ai.isAvailable
          ? await ai.interpret(
              transcript: text,
              categoryIds: state.categories
                  .map((category) => category.id)
                  .toList(),
            )
          : null;
      final parsed = result == null
          ? state.processSmartInput(text)
          : state.processSmartResult(text, result);
      if (fromVoice && result == null) {
        state.showToast(
          'Firebase AI is not configured; voice command parsed locally.',
        );
      }
      _controller.clear();
      _hasVoiceTranscript = false;
      if (mounted) setState(() {});
      if (parsed != null) {
        await Future<void>.delayed(const Duration(milliseconds: 600));
        if (!mounted) return;
        Navigator.of(context).pop();
        widget.onParsedTransaction(parsed);
      }
    } catch (error, stackTrace) {
      debugPrint('AI voice command failed: $error\n$stackTrace');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'AI could not interpret that command. Check your connection and Firebase setup, then try again.',
          ),
        ),
      );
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
                      'Smart Add',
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
                            'Ask about your spending, check your budget, or log a transaction quickly.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: widget.palette.textSecondary,
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            '"How much did I spend on food this month?"\n"Am I on track?"\n"Lunch 25"',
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
                        _hasVoiceTranscript = false;
                        setState(() {});
                      },
                      maxLines: 3,
                      minLines: 1,
                      style: TextStyle(
                        color: widget.palette.text,
                        fontSize: 16,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Type here...',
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
                    ? () => _process(fromVoice: _hasVoiceTranscript)
                    : null,
                icon: const Icon(LucideIcons.arrowRight, color: Colors.black),
                label: const Text(
                  'Process',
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
