import 'dart:convert';

import 'package:supabase_flutter/supabase_flutter.dart' show LocalStorage;

import 'secure_store.dart';

/// Persists the Supabase auth session in the Keychain / Android Keystore
/// instead of SharedPreferences (supabase_flutter's default).
class SecureSessionStorage extends LocalStorage {
  const SecureSessionStorage(this._store);

  static const key = 'vm_supabase_session';
  final SecureStore _store;

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> hasAccessToken() async => (await _store.read(key)) != null;

  @override
  Future<String?> accessToken() => _store.read(key);

  @override
  Future<void> removePersistedSession() => _store.delete(key);

  @override
  Future<void> persistSession(String persistSessionString) {
    // Validate shape before persisting; never log the value.
    jsonDecode(persistSessionString);
    return _store.write(key, persistSessionString);
  }
}
