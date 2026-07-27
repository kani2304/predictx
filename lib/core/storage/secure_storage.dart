import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../constants/app_constants.dart';

class SecureStorageService {
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
  );

  // ── Token management ──────────────────────────────────────────────
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await Future.wait([
      _storage.write(key: AppConstants.keyAccessToken, value: accessToken),
      _storage.write(key: AppConstants.keyRefreshToken, value: refreshToken),
    ]);
  }

  Future<String?> getAccessToken() =>
      _storage.read(key: AppConstants.keyAccessToken);

  Future<String?> getRefreshToken() =>
      _storage.read(key: AppConstants.keyRefreshToken);

  Future<void> deleteTokens() async {
    await Future.wait([
      _storage.delete(key: AppConstants.keyAccessToken),
      _storage.delete(key: AppConstants.keyRefreshToken),
    ]);
  }

  // ── User info ─────────────────────────────────────────────────────
  Future<void> saveUserId(String uid) =>
      _storage.write(key: AppConstants.keyUserId, value: uid);

  Future<String?> getUserId() =>
      _storage.read(key: AppConstants.keyUserId);

  Future<void> saveUserRole(String role) =>
      _storage.write(key: AppConstants.keyUserRole, value: role);

  Future<String?> getUserRole() =>
      _storage.read(key: AppConstants.keyUserRole);

  // ── Onboarding ───────────────────────────────────────────────────
  Future<void> setOnboarded() =>
      _storage.write(key: AppConstants.keyOnboarded, value: 'true');

  Future<bool> isOnboarded() async {
    final val = await _storage.read(key: AppConstants.keyOnboarded);
    return val == 'true';
  }

  // ── Clear all ─────────────────────────────────────────────────────
  Future<void> clearAll() => _storage.deleteAll();
}
