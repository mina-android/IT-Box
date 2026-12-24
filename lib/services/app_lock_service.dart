// lib/services/app_lock_service.dart
// Biometric + custom 4-6 digit PIN lock service backed by Android KeyStore
// (via ItboxSaf) and native BiometricPrompt / FLAG_SECURE (via MethodChannel).
// Mirrors the Expensy App Lock architecture adapted for ChangeNotifier.
import 'dart:convert';
import 'dart:math';
import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:itbox_saf/itbox_saf.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppLockService extends ChangeNotifier {
  static final AppLockService _instance = AppLockService._();
  factory AppLockService() => _instance;
  AppLockService._();

  static const _channel = MethodChannel('com.ma.itbox/security');
  static const _pinSecretKey = 'app_lock_pin_hash_v1';
  static const _pbkdf2Iterations = 50000;

  static const _prefEnabled = 'app_lock_enabled';
  static const _prefBiometric = 'app_lock_biometric_enabled';
  static const _prefPrivacy = 'app_lock_privacy_screen_enabled';
  static const _prefTimeout = 'app_lock_timeout_seconds';

  final Pbkdf2 _pbkdf2 = Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: _pbkdf2Iterations,
    bits: 256,
  );

  bool _appLockEnabled = false;
  bool _biometricUnlockEnabled = true;
  bool _privacyScreenEnabled = true;
  int _appLockTimeoutSeconds = 0;

  bool get appLockEnabled => _appLockEnabled;
  bool get biometricUnlockEnabled => _biometricUnlockEnabled;
  bool get privacyScreenEnabled => _privacyScreenEnabled;
  int get appLockTimeoutSeconds => _appLockTimeoutSeconds;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _appLockEnabled = prefs.getBool(_prefEnabled) ?? false;
    _biometricUnlockEnabled = prefs.getBool(_prefBiometric) ?? true;
    _privacyScreenEnabled = prefs.getBool(_prefPrivacy) ?? true;
    _appLockTimeoutSeconds = prefs.getInt(_prefTimeout) ?? 0;
    await setSecureFlag(_appLockEnabled && _privacyScreenEnabled);
    notifyListeners();
  }

  Future<void> setAppLockEnabled(bool value) async {
    _appLockEnabled = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefEnabled, value);
    await setSecureFlag(_appLockEnabled && _privacyScreenEnabled);
    notifyListeners();
  }

  Future<void> setBiometricUnlockEnabled(bool value) async {
    _biometricUnlockEnabled = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefBiometric, value);
    notifyListeners();
  }

  Future<void> setPrivacyScreenEnabled(bool value) async {
    _privacyScreenEnabled = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefPrivacy, value);
    await setSecureFlag(_appLockEnabled && _privacyScreenEnabled);
    notifyListeners();
  }

  Future<void> setAppLockTimeoutSeconds(int seconds) async {
    _appLockTimeoutSeconds = seconds;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_prefTimeout, seconds);
    notifyListeners();
  }

  Future<bool> canUseBiometrics() async {
    try {
      final res = await _channel.invokeMethod<bool>('canUseBiometrics');
      return res ?? false;
    } catch (e) {
      debugPrint('canUseBiometrics warning: $e');
      return false;
    }
  }

  Future<bool> authenticateBiometric({
    String title = 'Unlock IT Box',
    String subtitle = 'Authenticate to continue',
    String cancelLabel = 'Use PIN',
  }) async {
    try {
      final res = await _channel.invokeMethod<bool>('authenticateBiometric', {
        'title': title,
        'subtitle': subtitle,
        'cancelLabel': cancelLabel,
      });
      return res ?? false;
    } catch (e) {
      debugPrint('authenticateBiometric warning: $e');
      return false;
    }
  }

  Future<void> setSecureFlag(bool enabled) async {
    try {
      await _channel.invokeMethod('setSecureFlag', {'enabled': enabled});
    } catch (e) {
      debugPrint('setSecureFlag warning: $e');
    }
  }

  Future<bool> hasPin() async {
    try {
      final stored = await ItboxSaf.getSecret(_pinSecretKey);
      return stored != null && stored.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Future<bool> setPin(String pin) async {
    if (pin.length < 4 || pin.length > 6 || int.tryParse(pin) == null) {
      return false;
    }
    try {
      final rng = Random.secure();
      final salt = List<int>.generate(16, (_) => rng.nextInt(256));
      final key = await _pbkdf2.deriveKeyFromPassword(
        password: pin,
        nonce: salt,
      );
      final hashBytes = await key.extractBytes();
      final payload = jsonEncode({
        's': base64Encode(salt),
        'h': base64Encode(hashBytes),
      });
      return await ItboxSaf.setSecret(_pinSecretKey, payload);
    } catch (e) {
      debugPrint('setPin error: $e');
      return false;
    }
  }

  Future<bool> verifyPin(String pin) async {
    try {
      final stored = await ItboxSaf.getSecret(_pinSecretKey);
      if (stored == null || stored.isEmpty) {
        return false;
      }
      final map = jsonDecode(stored) as Map<String, dynamic>;
      final salt = base64Decode(map['s'] as String);
      final expectedHash = base64Decode(map['h'] as String);
      final derived = await _pbkdf2.deriveKeyFromPassword(
        password: pin,
        nonce: salt,
      );
      final actualHash = await derived.extractBytes();
      if (actualHash.length != expectedHash.length) {
        return false;
      }
      int diff = 0;
      for (int i = 0; i < actualHash.length; i++) {
        diff |= actualHash[i] ^ expectedHash[i];
      }
      return diff == 0;
    } catch (e) {
      debugPrint('verifyPin error: $e');
      return false;
    }
  }

  Future<void> clearPin() async {
    try {
      await ItboxSaf.clearSecret(_pinSecretKey);
    } catch (_) {}
  }
}
