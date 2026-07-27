import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import '../../../../core/services/api_key_service.dart';
import '../../domain/entities/assembly_guide.dart';

final assemblyLanguageProvider = StateProvider<String>((ref) => 'en');

enum AssemblyStatus { idle, capturing, analyzing, done, error }

class AssemblyState {
  final AssemblyStatus status;
  final XFile? capturedImage;
  final AssemblyGuide? guide;
  final String? error;
  final int currentStep;

  const AssemblyState({
    this.status = AssemblyStatus.idle,
    this.capturedImage,
    this.guide,
    this.error,
    this.currentStep = 0,
  });

  static const _keep = Object();

  AssemblyState copyWith({
    AssemblyStatus? status,
    XFile? capturedImage,
    AssemblyGuide? guide,
    Object? error = _keep,
    int? currentStep,
  }) =>
      AssemblyState(
        status:        status        ?? this.status,
        capturedImage: capturedImage ?? this.capturedImage,
        guide:         guide         ?? this.guide,
        error:         error == _keep ? this.error : error as String?,
        currentStep:   currentStep   ?? this.currentStep,
      );
}

class AssemblyGuideNotifier extends StateNotifier<AssemblyState> {
  final Ref _ref;
  AssemblyGuideNotifier(this._ref) : super(const AssemblyState());

  final _picker = ImagePicker();

  Future<void> captureFromCamera() async {
    state = state.copyWith(status: AssemblyStatus.capturing);
    try {
      final source = kIsWeb ? ImageSource.gallery : ImageSource.camera;
      final picked = await _picker.pickImage(
        source: source, imageQuality: 80, maxWidth: 1024,
      );
      if (picked == null) { state = state.copyWith(status: AssemblyStatus.idle); return; }
      state = state.copyWith(capturedImage: picked, status: AssemblyStatus.analyzing);
      await _analyzeImage(picked);
    } catch (e) {
      state = state.copyWith(status: AssemblyStatus.error, error: 'Camera error: $e');
    }
  }

  Future<void> pickFromGallery() async {
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery, imageQuality: 80, maxWidth: 1024,
      );
      if (picked == null) return;
      state = state.copyWith(capturedImage: picked, status: AssemblyStatus.analyzing);
      await _analyzeImage(picked);
    } catch (e) {
      state = state.copyWith(status: AssemblyStatus.error, error: 'Gallery error: $e');
    }
  }

  Future<void> _analyzeImage(XFile imageFile) async {
    final apiKey = _ref.read(apiKeyProvider);

    if (apiKey == null || apiKey.isEmpty) {
      state = state.copyWith(
        status: AssemblyStatus.error,
        error: 'No API key set. Please go to Settings and enter your Groq API key.',
      );
      return;
    }

    try {
      final bytes  = await imageFile.readAsBytes();
      final base64 = base64Encode(bytes);
      final ext    = imageFile.name.split('.').last.toLowerCase();
      final mime   = ext == 'png' ? 'image/png' : 'image/jpeg';

      const prompt = '''You are an expert mechanical engineering instructor helping beginner students assemble machines correctly.

Analyze this image and identify the machine or mechanical component shown. Then provide a complete assembly guide.

Respond ONLY with a valid JSON object (no markdown, no backticks) in this exact format:
{
  "machine_name_en": "Name of machine in English",
  "machine_name_hi": "मशीन का नाम हिंदी में",
  "machine_type": "type (e.g. 3d_printer, motor, pump, cnc, gear, bearing)",
  "description_en": "Brief description of what this machine does in English",
  "description_hi": "इस मशीन का संक्षिप्त विवरण हिंदी में",
  "difficulty": "Beginner / Intermediate / Advanced",
  "total_time": "estimated total assembly time e.g. 2 hours",
  "required_tools": ["tool1", "tool2", "tool3"],
  "safety_precautions": ["precaution1", "precaution2"],
  "steps": [
    {
      "step_number": 1,
      "title_en": "Step title in English",
      "title_hi": "चरण शीर्षक हिंदी में",
      "description_en": "Detailed step description in English for beginner students",
      "description_hi": "शुरुआती छात्रों के लिए हिंदी में विस्तृत चरण विवरण",
      "tools": ["tools needed for this step"],
      "warnings": ["warnings for this step"],
      "common_mistakes": ["common mistakes beginners make"],
      "estimated_time": "5 min",
      "icon": "🔧"
    }
  ],
  "common_errors": ["common assembly error 1", "common assembly error 2"],
  "maintenance_tip": "Key maintenance tip for this machine"
}

Provide 5-8 detailed steps. Be very specific and practical.''';

      // ── Groq Vision API (meta-llama/llama-4-scout-17b-16e-instruct supports vision) ──
      final response = await http.post(
        Uri.parse('https://api.groq.com/openai/v1/chat/completions'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $apiKey',
        },
        body: jsonEncode({
          'model': 'meta-llama/llama-4-scout-17b-16e-instruct',
          'messages': [
            {
              'role': 'user',
              'content': [
                {
                  'type': 'image_url',
                  'image_url': {'url': 'data:$mime;base64,$base64'},
                },
                {'type': 'text', 'text': prompt},
              ],
            }
          ],
          'temperature': 0.2,
          'max_tokens': 4000,
        }),
      );

      if (response.statusCode != 200) {
        final err = jsonDecode(response.body);
        final msg = err['error']?['message'] ?? response.body;
        throw Exception('Groq API error ${response.statusCode}: $msg');
      }

      final data         = jsonDecode(response.body);
      final responseText = data['choices'][0]['message']['content'] as String;

      final clean = responseText.replaceAll('```json', '').replaceAll('```', '').trim();
      final json  = jsonDecode(clean) as Map<String, dynamic>;
      final guide = AssemblyGuide.fromJson(json);

      state = state.copyWith(guide: guide, status: AssemblyStatus.done, currentStep: 0);
    } catch (e) {
      state = state.copyWith(
        status: AssemblyStatus.error,
        error:  'Analysis failed: $e\n\nCheck your Groq API key in Settings.',
      );
    }
  }

  void nextStep() {
    if (state.guide == null) return;
    final max = state.guide!.steps.length - 1;
    if (state.currentStep < max) state = state.copyWith(currentStep: state.currentStep + 1);
  }

  void prevStep() {
    if (state.currentStep > 0) state = state.copyWith(currentStep: state.currentStep - 1);
  }

  void goToStep(int index) => state = state.copyWith(currentStep: index);

  void reset() => state = const AssemblyState();
}

final assemblyGuideProvider =
    StateNotifierProvider<AssemblyGuideNotifier, AssemblyState>(
        (ref) => AssemblyGuideNotifier(ref));