import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const _keyGroqApiKey = 'groq_api_key';

const _storage = FlutterSecureStorage(
  aOptions: AndroidOptions(encryptedSharedPreferences: true),
);

final apiKeyProvider = StateNotifierProvider<ApiKeyNotifier, String?>(
    (ref) => ApiKeyNotifier());

class ApiKeyNotifier extends StateNotifier<String?> {
  ApiKeyNotifier() : super(null) { _load(); }

  Future<void> _load() async {
    state = await _storage.read(key: _keyGroqApiKey);
  }

  Future<void> saveKey(String key) async {
    await _storage.write(key: _keyGroqApiKey, value: key.trim());
    state = key.trim();
  }

  Future<void> clearKey() async {
    await _storage.delete(key: _keyGroqApiKey);
    state = null;
  }

  bool get hasKey => state != null && state!.isNotEmpty;
}