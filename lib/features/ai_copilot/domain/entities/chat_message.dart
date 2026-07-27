import 'package:equatable/equatable.dart';

enum MessageRole { user, assistant, system }

class ChatMessage extends Equatable {
  final String id;
  final MessageRole role;
  final String content;
  final DateTime timestamp;
  final bool isStreaming;

  const ChatMessage({
    required this.id,
    required this.role,
    required this.content,
    required this.timestamp,
    this.isStreaming = false,
  });

  ChatMessage copyWith({String? content, bool? isStreaming}) => ChatMessage(
        id:          id,
        role:        role,
        content:     content ?? this.content,
        timestamp:   timestamp,
        isStreaming: isStreaming ?? this.isStreaming,
      );

  bool get isUser      => role == MessageRole.user;
  bool get isAssistant => role == MessageRole.assistant;

  @override
  List<Object?> get props => [id, role, content];
}

// ── Quick prompts ─────────────────────────────────────────────────────
const List<String> quickPrompts = [
  'What is causing high vibration?',
  'When should I replace this bearing?',
  'How do I fix motor overheating?',
  'What maintenance should I do today?',
  'Explain the failure prediction results',
  'What are signs of bearing failure?',
  'How do I reduce machine downtime?',
  'What safety precautions should I take?',
];

const String _systemPrompt = '''
You are PredictX Copilot, an expert AI maintenance engineer with deep knowledge of:
- Industrial machinery (lathes, mills, pumps, motors, conveyors, compressors)
- Predictive maintenance techniques and best practices
- Sensor data interpretation (temperature, vibration, RPM)
- Root cause analysis and failure modes
- Safety protocols and OSHA standards
- Bearing, gear, belt, and seal maintenance
- Lubrication, alignment, and balancing

Always provide:
1. A clear diagnosis or direct answer
2. Root cause if applicable
3. Step-by-step maintenance instructions
4. Safety precautions
5. Urgency level (Immediate / Within 24h / Within 7 days / Scheduled)

Keep responses concise but complete. Use technical terms correctly.
Format lists with numbered steps when giving instructions.
''';
