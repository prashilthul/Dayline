import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// The API key never touches the JSON store. flutter_secure_storage keeps it
/// behind the platform keystore (Android Keystore, AES-GCM with a hardware
/// backed key), so the value is encrypted at rest and unreadable to other apps
/// and to backups.
class Secrets {
  Secrets({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  static const String apiKeyName = 'dayline.api.key.v1';

  final FlutterSecureStorage _storage;

  /// A key that cannot be decrypted is treated as no key: the reader can
  /// paste a new one, which is better than an app that will not open.
  Future<String?> readApiKey() async {
    try {
      final value = await _storage.read(key: apiKeyName);
      final trimmed = value?.trim();
      return trimmed == null || trimmed.isEmpty ? null : trimmed;
    } on PlatformException catch (error) {
      debugPrint('secure storage unreadable: $error');
      return null;
    }
  }

  Future<void> writeApiKey(String value) =>
      _storage.write(key: apiKeyName, value: value.trim());

  Future<void> deleteApiKey() => _storage.delete(key: apiKeyName);
}

/// Desktop previews have no keyring. The quote service accepts this seam so a
/// headless `flutter run -d linux` shows the app instead of a libsecret crash;
/// the phone never sees it.
class NoSecrets {
  Future<String?> readApiKey() async => null;
  Future<void> writeApiKey(String value) async {}
  Future<void> deleteApiKey() async {}
}