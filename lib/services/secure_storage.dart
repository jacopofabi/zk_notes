import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorage {
  static const _storage = FlutterSecureStorage();

  // Chiavi per salvare i dati
  static const _keyMasterPassword = 'master_password';
  static const _timeoutKey = 'session_timeout_seconds';

 // Salva la master password in modo sicuro
  static Future<void> setMasterPassword(String password) async {
    await _storage.write(key: _keyMasterPassword, value: password);
  }

  // Legge la master password salvata
  static Future<String?> getMasterPassword() async {
    return await _storage.read(key: _keyMasterPassword);
  }

  // Cancella la master password salvata
  static Future<void> deleteMasterPassword() async {
    await _storage.delete(key: _keyMasterPassword);
  }

  // Salva il timeout in modo sicuro
  static Future<void> setSessionTimeout(int seconds) async {
    final storage = FlutterSecureStorage();
    await storage.write(key: _timeoutKey, value: seconds.toString());
  }

  // Legge il timeout salvato
  static Future<int> getSessionTimeout() async {
    final storage = FlutterSecureStorage();
    final value = await storage.read(key: _timeoutKey);
    return int.tryParse(value ?? '') ?? 60; // default 60 secondi
  }

  // Cancella **tutti** i dati salvati in secure storage (usato per logout/reset)
  static Future<void> clearAll() async {
    await _storage.deleteAll();
  }

  static bool isPasswordValid(String password) {
    final hasUppercase = RegExp(r'[A-Z]').hasMatch(password);
    final hasLowercase = RegExp(r'[a-z]').hasMatch(password);
    final hasDigit = RegExp(r'\d').hasMatch(password);
    final hasSpecialChar = RegExp(r'[!@#\$%^&*(),.?":{}|<>]').hasMatch(password);
    final hasMinLength = password.length >= 10;

    return hasUppercase && hasLowercase && hasDigit && hasSpecialChar && hasMinLength;
  }

}
