import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../machines/presentation/widgets/machine_status_badge.dart';
import '../../domain/entities/chat_message.dart';
import '../providers/copilot_provider.dart';

class AiCopilotScreen extends ConsumerStatefulWidget {
  final String? machineId;
  final String? machineName;
  const AiCopilotScreen({super.key, this.machineId, this.machineName});

  @override
  ConsumerState<AiCopilotScreen> createState() => _AiCopilotScreenState();
}

class _AiCopilotScreenState extends ConsumerState<AiCopilotScreen>
    with SingleTickerProviderStateMixin {
  final _textCtrl   = TextEditingController();
  final _scrollCtrl = ScrollController();
  final _speech     = stt.SpeechToText();

  bool _isListening = false;
  bool _speechAvailable = false;
  bool _showQuickPrompts = true;

  late AnimationController _sendBtnCtrl;
  late Animation<double>   _sendBtnScale;

  @override
  void initState() {
    super.initState();
    _sendBtnCtrl = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 150),
      lowerBound: 0.9, upperBound: 1.0,
    )..value = 1.0;
    _sendBtnScale = _sendBtnCtrl;

    _initSpeech();

    // Set machine context if provided
    if (widget.machineId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(copilotProvider.notifier).setMachineContext(
          'Machine: ${widget.machineName ?? widget.machineId}\n'
          'Machine ID: ${widget.machineId}',
        );
      });
    }
  }

  Future<void> _initSpeech() async {
    _speechAvailable = await _speech.initialize(
      onError: (_) => setState(() => _isListening = false),
      onStatus: (status) {
        if (status == 'done' || status == 'notListening') {
          setState(() => _isListening = false);
        }
      },
    );
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _textCtrl.dispose();
    _scrollCtrl.dispose();
    _sendBtnCtrl.dispose();
    _speech.stop();
    super.dispose();
  }

  void _send() {
    final text = _textCtrl.text.trim();
    if (text.isEmpty) return;
    _textCtrl.clear();
    setState(() => _showQuickPrompts = false);
    ref.read(copilotProvider.notifier).sendMessage(text);
    _scrollToBottom();
  }

  void _sendQuick(String prompt) {
    setState(() => _showQuickPrompts = false);
    ref.read(copilotProvider.notifier).sendMessage(prompt);
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent + 200,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _toggleVoice() async {
    if (!_speechAvailable) return;
    if (_isListening) {
      await _speech.stop();
      setState(() => _isListening = false);
    } else {
      setState(() => _isListening = true);
      await _speech.listen(
        onResult: (result) {
          _textCtrl.text = result.recognizedWords;
          _textCtrl.selection = TextSelection.fromPosition(
              TextPosition(offset: _textCtrl.text.length));
          if (result.finalResult) {
            setState(() => _isListening = false);
          }
        },
        listenFor: const Duration(seconds: 30),
        pauseFor:  const Duration(seconds: 4),
        cancelOnError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(copilotProvider);

    // Auto-scroll when new messages arrive
    ref.listen(copilotProvider, (_, next) {
      if (next.messages.isNotEmpty) _scrollToBottom();
    });

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surfaceContainer,
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
        ),
        title: Row(
          children: [
            Container(
              width: 36, height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primary.withOpacity(0.15),
                border: Border.all(color: AppColors.primary.withOpacity(0.4)),
              ),
              child: const Icon(Icons.smart_toy_outlined,
                  size: 20, color: AppColors.primary),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('PredictX Copilot',
                    style: AppTextStyles.titleLarge),
                Row(children: [
                  PulsingDot(color: AppColors.secondary, size: 6),
                  const SizedBox(width: 5),
                  Text('AI Maintenance Expert',
                      style: AppTextStyles.bodySmall
                          .copyWith(color: AppColors.secondary, fontSize: 10)),
                ]),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () => _showClearDialog(context),
            icon: const Icon(Icons.refresh_rounded, size: 20),
            tooltip: 'Clear chat',
          ),
        ],
        bottom: widget.machineId != null
            ? PreferredSize(
                preferredSize: const Size.fromHeight(30),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  color: AppColors.primary.withOpacity(0.08),
                  child: Row(children: [
                    const Icon(Icons.precision_manufacturing_outlined,
                        size: 12, color: AppColors.primary),
                    const SizedBox(width: 6),
                    Text(
                      'Context: ${widget.machineName ?? widget.machineId}',
                      style: AppTextStyles.bodySmall
                          .copyWith(color: AppColors.primary, fontSize: 11),
                    ),
                  ]),
                ),
              )
            : null,
      ),
      body: Column(
        children: [
          // ── Message list ──────────────────────────────────────────
          Expanded(
            child: ListView.builder(
              controller: _scrollCtrl,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              itemCount: state.messages.length +
                  (_showQuickPrompts && state.messages.length <= 1 ? 1 : 0),
              itemBuilder: (_, i) {
                // Quick prompts as first item after welcome
                if (_showQuickPrompts &&
                    state.messages.length <= 1 &&
                    i == state.messages.length) {
                  return _QuickPromptsGrid(onTap: _sendQuick);
                }
                final msg = state.messages[i];
                return _MessageBubble(message: msg);
              },
            ),
          ),

          // ── Error banner ──────────────────────────────────────────
          if (state.error != null)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.critical.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.critical.withOpacity(0.3)),
              ),
              child: Row(children: [
                const Icon(Icons.error_outline_rounded,
                    color: AppColors.critical, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(state.error!,
                      style: AppTextStyles.bodySmall
                          .copyWith(color: AppColors.critical)),
                ),
              ]),
            ),

          // ── Typing indicator ──────────────────────────────────────
          if (state.isTyping)
            Padding(
              padding: const EdgeInsets.only(left: 16, bottom: 4),
              child: Row(children: [
                const _TypingDots(),
                const SizedBox(width: 8),
                Text('Copilot is thinking…',
                    style: AppTextStyles.bodySmall
                        .copyWith(color: AppColors.textSecondary, fontSize: 11)),
              ]),
            ),

          // ── Voice listening indicator ─────────────────────────────
          if (_isListening)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  PulsingDot(color: AppColors.critical, size: 8),
                  const SizedBox(width: 8),
                  Text('Listening…',
                      style: AppTextStyles.bodySmall
                          .copyWith(color: AppColors.critical, letterSpacing: 1)),
                ],
              ),
            ),

          // ── Input bar ─────────────────────────────────────────────
          _InputBar(
            controller:  _textCtrl,
            isTyping:    state.isTyping,
            isListening: _isListening,
            speechAvailable: _speechAvailable,
            onSend:      _send,
            onVoice:     _toggleVoice,
          ),
        ],
      ),
    );
  }

  void _showClearDialog(BuildContext ctx) {
    showDialog(
      context: ctx,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surfaceContainer,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Clear Chat', style: AppTextStyles.headlineMedium),
        content: Text('Start a fresh conversation?',
            style: AppTextStyles.bodyMedium),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: () {
              ref.read(copilotProvider.notifier).clearChat();
              setState(() => _showQuickPrompts = true);
              Navigator.pop(ctx);
            },
            child: const Text('Clear'),
          ),
        ],
      ),
    );
  }
}

// ── Message bubble ────────────────────────────────────────────────────
class _MessageBubble extends StatelessWidget {
  final ChatMessage message;
  const _MessageBubble({required this.message});

  @override
  Widget build(BuildContext context) {
    final isUser = message.isUser;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isUser) ...[
            Container(
              width: 30, height: 30,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primary.withOpacity(0.15),
                border: Border.all(color: AppColors.primary.withOpacity(0.3)),
              ),
              child: const Icon(Icons.smart_toy_outlined,
                  size: 16, color: AppColors.primary),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: GestureDetector(
              onLongPress: () {
                Clipboard.setData(ClipboardData(text: message.content));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Copied to clipboard'),
                    duration: Duration(seconds: 1),
                  ),
                );
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.of(context).size.width * 0.78,
                ),
                decoration: BoxDecoration(
                  color: isUser
                      ? AppColors.primary.withOpacity(0.15)
                      : AppColors.surfaceVariant,
                  borderRadius: BorderRadius.only(
                    topLeft:     const Radius.circular(16),
                    topRight:    const Radius.circular(16),
                    bottomLeft:  Radius.circular(isUser ? 16 : 4),
                    bottomRight: Radius.circular(isUser ? 4 : 16),
                  ),
                  border: Border.all(
                    color: isUser
                        ? AppColors.primary.withOpacity(0.3)
                        : AppColors.outlineVariant,
                  ),
                  boxShadow: isUser
                      ? [BoxShadow(
                          color: AppColors.primary.withOpacity(0.1),
                          blurRadius: 8)]
                      : null,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _FormattedText(
                      text: message.content.isEmpty && message.isStreaming
                          ? '▋'
                          : message.content,
                      isUser: isUser,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _fmt(message.timestamp),
                      style: AppTextStyles.bodySmall.copyWith(
                        fontSize: 9,
                        color: AppColors.textHint,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (isUser) const SizedBox(width: 8),
        ],
      ),
    );
  }

  String _fmt(DateTime t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
}

// ── Formatted text - handles numbered lists and bold ─────────────────
class _FormattedText extends StatelessWidget {
  final String text;
  final bool isUser;
  const _FormattedText({required this.text, required this.isUser});

  @override
  Widget build(BuildContext context) {
    final lines = text.split('\n');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: lines.map((line) {
        // Numbered list
        final numMatch = RegExp(r'^\d+\.\s').firstMatch(line);
        if (numMatch != null) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(line,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: isUser
                      ? AppColors.textPrimary
                      : AppColors.textPrimary,
                  height: 1.5,
                )),
          );
        }
        // Bold line (starts with **)
        if (line.startsWith('**') && line.endsWith('**') && line.length > 4) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 4, top: 4),
            child: Text(line.substring(2, line.length - 2),
                style: AppTextStyles.titleMedium.copyWith(
                  color: isUser ? AppColors.primary : AppColors.textPrimary,
                )),
          );
        }
        // Bullet point
        if (line.startsWith('- ') || line.startsWith('• ')) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 3, left: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('•  ',
                    style: AppTextStyles.bodyMedium
                        .copyWith(color: AppColors.primary)),
                Expanded(
                  child: Text(
                    line.startsWith('- ') ? line.substring(2) : line.substring(2),
                    style: AppTextStyles.bodyMedium.copyWith(height: 1.4),
                  ),
                ),
              ],
            ),
          );
        }
        // Normal line
        return Text(line,
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textPrimary,
              height: 1.5,
            ));
      }).toList(),
    );
  }
}

// ── Quick prompts grid ────────────────────────────────────────────────
class _QuickPromptsGrid extends StatelessWidget {
  final void Function(String) onTap;
  const _QuickPromptsGrid({required this.onTap});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text('QUICK QUESTIONS',
                style: AppTextStyles.bodySmall
                    .copyWith(letterSpacing: 2, color: AppColors.textSecondary)),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: quickPrompts.map((p) => GestureDetector(
              onTap: () => onTap(p),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.primary.withOpacity(0.25)),
                ),
                child: Text(p,
                    style: AppTextStyles.bodySmall
                        .copyWith(color: AppColors.primary, fontSize: 12)),
              ),
            )).toList(),
          ),
          const SizedBox(height: 16),
        ],
      );
}

// ── Input bar ─────────────────────────────────────────────────────────
class _InputBar extends StatelessWidget {
  final TextEditingController controller;
  final bool isTyping;
  final bool isListening;
  final bool speechAvailable;
  final VoidCallback onSend;
  final VoidCallback onVoice;
  const _InputBar({
    required this.controller,
    required this.isTyping,
    required this.isListening,
    required this.speechAvailable,
    required this.onSend,
    required this.onVoice,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.only(
          left: 12,
          right: 12,
          top: 10,
          bottom: MediaQuery.of(context).padding.bottom + 12,
        ),
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: const Border(top: BorderSide(color: AppColors.outlineVariant)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            // Voice button
            if (speechAvailable)
              GestureDetector(
                onTap: onVoice,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 40, height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isListening
                        ? AppColors.critical.withOpacity(0.2)
                        : AppColors.surfaceVariant,
                    border: Border.all(
                      color: isListening
                          ? AppColors.critical
                          : AppColors.outlineVariant,
                    ),
                  ),
                  child: Icon(
                    isListening ? Icons.stop_rounded : Icons.mic_outlined,
                    color: isListening ? AppColors.critical : AppColors.textSecondary,
                    size: 20,
                  ),
                ),
              ),
            const SizedBox(width: 8),

            // Text field
            Expanded(
              child: Container(
                constraints: const BoxConstraints(maxHeight: 120),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.outlineVariant),
                ),
                child: TextField(
                  controller:     controller,
                  maxLines:       null,
                  textInputAction: TextInputAction.send,
                  onSubmitted:    (_) => onSend(),
                  style:          AppTextStyles.bodyMedium
                      .copyWith(color: AppColors.textPrimary),
                  cursorColor:    AppColors.primary,
                  decoration: InputDecoration(
                    hintText:     'Ask about machine health, maintenance…',
                    hintStyle:    AppTextStyles.bodySmall,
                    border:       InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),

            // Send button
            GestureDetector(
              onTap: isTyping ? null : onSend,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 40, height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isTyping
                      ? AppColors.surfaceVariant
                      : AppColors.primary,
                  boxShadow: isTyping
                      ? null
                      : [BoxShadow(
                          color: AppColors.primary.withOpacity(0.4),
                          blurRadius: 10)],
                ),
                child: Icon(
                  isTyping ? Icons.hourglass_empty_rounded : Icons.send_rounded,
                  color: isTyping ? AppColors.textSecondary : AppColors.background,
                  size: 18,
                ),
              ),
            ),
          ],
        ),
      );
}

// ── Typing dots ───────────────────────────────────────────────────────
class _TypingDots extends StatefulWidget {
  const _TypingDots();
  @override
  State<_TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<_TypingDots>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900))
      ..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _ctrl,
    builder: (_, __) => Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(3, (i) {
        final opacity = ((_ctrl.value * 3 - i) % 1.0).clamp(0.2, 1.0);
        return Container(
          width: 6, height: 6,
          margin: const EdgeInsets.only(right: 4),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.primary.withOpacity(opacity),
          ),
        );
      }),
    ),
  );
}
