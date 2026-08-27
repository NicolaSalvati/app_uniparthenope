import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Storage cifrato per username/password (Keychain su iOS, EncryptedSharedPreferences/
/// Keystore su Android) usato dal "ricordami" e dal login biometrico.
///
/// Le due funzioni hanno storage indipendenti (chiavi diverse): disattivare
/// "ricorda credenziali" non deve spegnere Face ID/Touch ID già attivato, e
/// viceversa — sono due opt-in separati dell'utente, non la stessa cosa.
class SecureCredentialsStore {
  SecureCredentialsStore._();

  static const _storage = FlutterSecureStorage();

  // ---- "Ricorda credenziali" (prefill dei campi username/password) ----
  static const _usernameKey = 'saved_username';
  static const _passwordKey = 'saved_password';

  static Future<void> save({
    required String username,
    required String password,
  }) async {
    await _storage.write(key: _usernameKey, value: username);
    await _storage.write(key: _passwordKey, value: password);
  }

  static Future<({String username, String password})?> read() async {
    final username = await _storage.read(key: _usernameKey);
    final password = await _storage.read(key: _passwordKey);
    if (username == null || password == null) return null;
    return (username: username, password: password);
  }

  static Future<void> clear() async {
    await _storage.delete(key: _usernameKey);
    await _storage.delete(key: _passwordKey);
  }

  // ---- Face ID / Touch ID (credenziali usate SOLO dopo sblocco biometrico) ----
  static const _bioUsernameKey = 'biometric_username';
  static const _bioPasswordKey = 'biometric_password';
  static const _bioEnabledKey = 'biometric_login_enabled';
  static const _bioPromptDismissedKey = 'biometric_prompt_dismissed';

  static Future<void> saveBiometricCredentials({
    required String username,
    required String password,
  }) async {
    await _storage.write(key: _bioUsernameKey, value: username);
    await _storage.write(key: _bioPasswordKey, value: password);
  }

  static Future<({String username, String password})?>
      readBiometricCredentials() async {
    final username = await _storage.read(key: _bioUsernameKey);
    final password = await _storage.read(key: _bioPasswordKey);
    if (username == null || password == null) return null;
    return (username: username, password: password);
  }

  static Future<void> clearBiometricCredentials() async {
    await _storage.delete(key: _bioUsernameKey);
    await _storage.delete(key: _bioPasswordKey);
    await _storage.delete(key: _bioEnabledKey);
  }

  static Future<bool> isBiometricEnabled() async {
    return await _storage.read(key: _bioEnabledKey) == 'true';
  }

  static Future<void> setBiometricEnabled(bool enabled) async {
    if (enabled) {
      await _storage.write(key: _bioEnabledKey, value: 'true');
    } else {
      await _storage.delete(key: _bioEnabledKey);
    }
  }

  /// L'utente ha già visto e rifiutato la proposta "attiva Face ID": non
  /// gliela riproponiamo ad ogni login, altrimenti diventa fastidiosa.
  static Future<bool> isBiometricPromptDismissed() async {
    return await _storage.read(key: _bioPromptDismissedKey) == 'true';
  }

  static Future<void> setBiometricPromptDismissed() async {
    await _storage.write(key: _bioPromptDismissedKey, value: 'true');
  }
}
