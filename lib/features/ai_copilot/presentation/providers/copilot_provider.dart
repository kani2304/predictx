import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';
import '../../domain/entities/chat_message.dart';
import '../../../../core/services/api_key_service.dart';

const _uuid = Uuid();

const _systemPrompt =
    'You are PredictX Copilot, an expert AI assistant specialising in '
    'industrial predictive maintenance and mechanical engineering. '
    'You help technicians diagnose machine faults, interpret sensor data '
    '(temperature, vibration, RPM, pressure), plan maintenance schedules, '
    'and understand failure modes. Provide concise, actionable answers. '
    'When sensor values or machine context are provided, use them to give '
    'specific, data-driven recommendations. Always prioritise safety. '
    'For urgent issues always state urgency level: IMMEDIATE / 24H / 7DAYS / SCHEDULED.';

class CopilotState {
  final List<ChatMessage> messages;
  final bool isTyping;
  final String? error;
  final String? machineContext;

  const CopilotState({
    this.messages = const [],
    this.isTyping = false,
    this.error,
    this.machineContext,
  });

  CopilotState copyWith({
    List<ChatMessage>? messages,
    bool? isTyping,
    String? error,
    String? machineContext,
  }) =>
      CopilotState(
        messages:       messages       ?? this.messages,
        isTyping:       isTyping       ?? this.isTyping,
        error:          error,
        machineContext: machineContext ?? this.machineContext,
      );
}

class CopilotNotifier extends StateNotifier<CopilotState> {
  final Ref _ref;
  CopilotNotifier(this._ref) : super(const CopilotState()) { _addWelcome(); }

  void _addWelcome() {
    state = state.copyWith(messages: [
      ChatMessage(
        id: _uuid.v4(), role: MessageRole.assistant,
        content: '👋 Hello! I\'m **PredictX Copilot** — your AI maintenance engineer.\n\n'
                 'I can help you:\n'
                 '• Diagnose machine faults from sensor data\n'
                 '• Plan maintenance schedules\n'
                 '• Interpret vibration, temperature & RPM readings\n'
                 '• Identify failure modes before they happen\n\n'
                 'What can I help you with today?',
        timestamp: DateTime.now(),
      ),
    ]);
  }

  void setMachineContext(String? context) {
    state = state.copyWith(machineContext: context);
    if (context != null) {
      state = state.copyWith(messages: [...state.messages, ChatMessage(
        id: _uuid.v4(), role: MessageRole.assistant,
        content: '🔧 Machine context loaded. I can now give you specific recommendations.',
        timestamp: DateTime.now(),
      )]);
    }
  }

  void clearChat() { state = const CopilotState(); _addWelcome(); }

  Future<void> sendMessage(String userText) async {
    if (userText.trim().isEmpty || state.isTyping) return;

    final apiKey = _ref.read(apiKeyProvider);

    final userMsg = ChatMessage(
      id: _uuid.v4(), role: MessageRole.user,
      content: userText.trim(), timestamp: DateTime.now(),
    );
    final assistantId = _uuid.v4();
    final assistantMsg = ChatMessage(
      id: assistantId, role: MessageRole.assistant,
      content: '', timestamp: DateTime.now(), isStreaming: true,
    );

    state = state.copyWith(
      messages: [...state.messages, userMsg, assistantMsg],
      isTyping: true, error: null,
    );

    if (apiKey == null || apiKey.isEmpty) {
      await _fallbackResponse(assistantId, userText);
      return;
    }

    try {
      // Build message history for Groq (OpenAI-compatible format)
      final systemContent = state.machineContext != null
          ? '$_systemPrompt\n\nCurrent machine context:\n${state.machineContext}'
          : _systemPrompt;

      final history = state.messages
          .where((m) => !m.isStreaming && m.role != MessageRole.system)
          .toList();
      final last20 = history.length > 20 ? history.sublist(history.length - 20) : history;

      final messages = [
        {'role': 'system', 'content': systemContent},
        ...last20.map((m) => {
          'role': m.role == MessageRole.user ? 'user' : 'assistant',
          'content': m.content,
        }),
      ];

      // ── Groq streaming API ────────────────────────────────────────
      final request = http.Request(
        'POST', Uri.parse('https://api.groq.com/openai/v1/chat/completions'),
      );
      request.headers['Content-Type'] = 'application/json';
      request.headers['Authorization'] = 'Bearer $apiKey';
      request.body = jsonEncode({
        'model': 'llama-3.3-70b-versatile',
        'messages': messages,
        'temperature': 0.7,
        'max_tokens': 1024,
        'stream': true,
      });

      final streamed = await request.send();

      if (streamed.statusCode != 200) {
        final err = await streamed.stream.bytesToString();
        final decoded = jsonDecode(err);
        throw Exception('Groq error ${streamed.statusCode}: ${decoded['error']?['message'] ?? err}');
      }

      String accumulated = '';
      await for (final chunk in streamed.stream.transform(utf8.decoder)) {
        for (final line in chunk.split('\n')) {
          if (!line.startsWith('data: ')) continue;
          final data = line.substring(6).trim();
          if (data.isEmpty || data == '[DONE]') continue;
          try {
            final json   = jsonDecode(data);
            final delta  = json['choices'][0]['delta']['content'] as String? ?? '';
            accumulated += delta;
            final updated = state.messages.map((m) =>
                m.id == assistantId ? m.copyWith(content: accumulated, isStreaming: true) : m
            ).toList();
            state = state.copyWith(messages: updated);
          } catch (_) {}
        }
      }

      final done = state.messages.map((m) =>
          m.id == assistantId ? m.copyWith(content: accumulated, isStreaming: false) : m
      ).toList();
      state = state.copyWith(messages: done, isTyping: false);
    } catch (e) {
      final msgs = state.messages.where((m) => m.id != assistantId).toList();
      state = state.copyWith(
        messages: msgs, isTyping: false,
        error: 'Failed: $e\n\nCheck your Groq API key in Settings.',
      );
    }
  }

  Future<void> _fallbackResponse(String assistantId, String query) async {
    await Future.delayed(const Duration(milliseconds: 800));
    final q = query.toLowerCase();
    String response;

    if (q.contains('vibrat')) {
      response = '**High Vibration Diagnosis**\n\nCommon causes:\n'
          '1. **Imbalance** — Uneven mass distribution\n'
          '2. **Misalignment** — Use laser alignment tools\n'
          '3. **Bearing failure** — Check temps and noise\n'
          '4. **Looseness** — Inspect mounting bolts\n\n'
          '⏱️ If vibration > 14 mm/s, stop machine immediately.\n\n'
          '_Add your Groq API key in Settings for live AI responses._';
    } else if (q.contains('temp') || q.contains('hot')) {
      response = '**Overheating Diagnosis**\n\n'
          '1. Check lubrication level and quality\n'
          '2. Clean heat exchangers\n'
          '3. Verify not operating above rated load\n'
          '4. Check bearing condition\n\n'
          '⚠️ If temp > 90°C, shut down immediately.\n\n'
          '_Add your Groq API key in Settings for live AI responses._';
    } else {
      response = '**PredictX Copilot** 🤖\n\n'
          'Running in offline mode. To enable full AI responses:\n\n'
          '1. Go to **Settings → AI COPILOT**\n'
          '2. Enter your **Groq API key** (free at console.groq.com)\n'
          '3. Tap **Save Key**\n\n'
          'I can answer questions about vibration, temperature, bearings, and maintenance.';
    }

    String accumulated = '';
    final words = response.split(' ');
    for (var i = 0; i < words.length; i++) {
      await Future.delayed(const Duration(milliseconds: 18));
      accumulated += (i == 0 ? '' : ' ') + words[i];
      if (!mounted) return;
      final updated = state.messages.map((m) =>
          m.id == assistantId ? m.copyWith(content: accumulated, isStreaming: true) : m
      ).toList();
      state = state.copyWith(messages: updated);
    }

    final done = state.messages.map((m) =>
        m.id == assistantId ? m.copyWith(content: accumulated, isStreaming: false) : m
    ).toList();
    state = state.copyWith(messages: done, isTyping: false);
  }

  bool get mounted => true;
}

final copilotProvider =
    StateNotifierProvider<CopilotNotifier, CopilotState>(
        (ref) => CopilotNotifier(ref));