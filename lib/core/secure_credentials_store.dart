import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Storage cifrato per username/password (Keychain su iOS, EncryptedSharedPreferences/
/// Keystore su Android) usato dal "ricordami" e dallo shortcut di login biometrico.
///
/// Sostituisce il precedente salvataggio in chiaro su SharedPreferences: stesso
/// comportamento lato utente, dati a riposo cifrati dal sistema operativo.
class SecureCredentialsStore {
  SecureCredentialsStore._();

  static const _storage = FlutterSecureStorage();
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
}
