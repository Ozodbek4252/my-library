import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

/// Remembers who this install is to the book service.
///
/// The service has no accounts. An install enrols once with a random id and
/// gets a token back. The token is sent with every book it submits.
abstract class DeviceCredentials {
  /// The random id of this install. Made on first use, then kept.
  Future<String> deviceId();

  /// The saved token, or null if this install has not enrolled yet.
  Future<String?> readToken();

  Future<void> saveToken(String token);

  /// Forgets the token, for when the service no longer accepts it.
  Future<void> clearToken();
}

/// Keeps the id and the token in the app's preferences.
class PreferencesDeviceCredentials implements DeviceCredentials {
  PreferencesDeviceCredentials(this._preferences);

  final SharedPreferences _preferences;

  static const _idKey = 'book_api.device_id';
  static const _tokenKey = 'book_api.device_token';

  @override
  Future<String> deviceId() async {
    final saved = _preferences.getString(_idKey);
    if (saved != null && saved.isNotEmpty) return saved;

    final id = newUuid();
    await _preferences.setString(_idKey, id);
    return id;
  }

  @override
  Future<String?> readToken() async {
    final saved = _preferences.getString(_tokenKey);
    return saved == null || saved.isEmpty ? null : saved;
  }

  @override
  Future<void> saveToken(String token) =>
      _preferences.setString(_tokenKey, token);

  @override
  Future<void> clearToken() => _preferences.remove(_tokenKey);

  /// A random version 4 UUID, which is the shape the service asks for.
  static String newUuid([Random? random]) {
    final rng = random ?? Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-'
        '${hex.substring(20)}';
  }
}
