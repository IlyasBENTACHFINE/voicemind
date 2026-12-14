import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/errors/failures.dart';
import '../../../core/providers.dart';

class AuthUser {
  const AuthUser({required this.id, this.email, this.isAnonymous = false});
  final String id;
  final String? email;
  final bool isAnonymous;
}

enum SignUpOutcome { signedIn, confirmationRequired }

abstract class AuthRepository {
  /// False in demo mode: no backend, guest-only.
  bool get isAvailable;
  AuthUser? get currentUser;
  Stream<AuthUser?> authChanges();
  Future<String?> accessToken();
  Future<void> signInWithEmail(String email, String password);
  Future<SignUpOutcome> signUpWithEmail(String email, String password);
  Future<void> resetPassword(String email);
  Future<void> signInWithGoogle();
  Future<void> signInWithApple();
  Future<void> signOut();

  /// Deletes the server account and all server data (Edge Function).
  Future<void> deleteAccount();
}

const authRedirectUri = 'com.voicemind.app://login-callback';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final config = ref.watch(appConfigProvider);
  if (!config.hasBackend) return GuestOnlyAuthRepository();
  return SupabaseAuthRepository(sb.Supabase.instance.client);
});

final authStateProvider = StreamProvider<AuthUser?>((ref) {
  final repo = ref.watch(authRepositoryProvider);
  return repo.authChanges();
});

final currentUserProvider = Provider<AuthUser?>(
  (ref) =>
      ref.watch(authStateProvider).value ??
      ref.read(authRepositoryProvider).currentUser,
);

class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._client);

  final sb.SupabaseClient _client;

  static AuthUser? _map(sb.User? u) => u == null
      ? null
      : AuthUser(id: u.id, email: u.email, isAnonymous: u.isAnonymous);

  @override
  bool get isAvailable => true;

  @override
  AuthUser? get currentUser => _map(_client.auth.currentUser);

  @override
  Stream<AuthUser?> authChanges() async* {
    yield currentUser;
    yield* _client.auth.onAuthStateChange.map((s) => _map(s.session?.user));
  }

  @override
  Future<String?> accessToken() async {
    final session = _client.auth.currentSession;
    if (session == null) return null;
    if (session.isExpired) {
      final refreshed = await _client.auth.refreshSession();
      return refreshed.session?.accessToken;
    }
    return session.accessToken;
  }

  @override
  Future<void> signInWithEmail(String email, String password) => _guard(
    () => _client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    ),
  );

  @override
  Future<SignUpOutcome> signUpWithEmail(String email, String password) async {
    final res = await _guard(
      () => _client.auth.signUp(
        email: email.trim(),
        password: password,
        emailRedirectTo: authRedirectUri,
      ),
    );
    return res.session == null
        ? SignUpOutcome.confirmationRequired
        : SignUpOutcome.signedIn;
  }

  @override
  Future<void> resetPassword(String email) => _guard(
    () => _client.auth.resetPasswordForEmail(
      email.trim(),
      redirectTo: authRedirectUri,
    ),
  );

  @override
  Future<void> signInWithGoogle() => _guard(
    () => _client.auth.signInWithOAuth(
      sb.OAuthProvider.google,
      redirectTo: authRedirectUri,
    ),
  );

  @override
  Future<void> signInWithApple() => _guard(
    () => _client.auth.signInWithOAuth(
      sb.OAuthProvider.apple,
      redirectTo: authRedirectUri,
    ),
  );

  @override
  Future<void> signOut() => _client.auth.signOut();

  @override
  Future<void> deleteAccount() async {
    final res = await _client.functions.invoke(
      'delete-account',
      method: sb.HttpMethod.post,
    );
    if (res.status != 200) {
      throw AppFailure(FailureKind.server, 'delete-account ${res.status}');
    }
    await _client.auth.signOut();
  }

  Future<T> _guard<T>(Future<T> Function() fn) async {
    try {
      return await fn();
    } on sb.AuthException catch (e) {
      throw AppFailure(FailureKind.unauthorized, e.message);
    }
  }
}

/// Demo-mode implementation: there is no account system without a backend.
/// All methods except sign-out fail with [FailureKind.notConfigured]; the UI
/// hides sign-in options and explains why.
class GuestOnlyAuthRepository implements AuthRepository {
  @override
  bool get isAvailable => false;
  @override
  AuthUser? get currentUser => null;
  @override
  Stream<AuthUser?> authChanges() => Stream.value(null);
  @override
  Future<String?> accessToken() async => null;

  Never _na() => throw const AppFailure(FailureKind.notConfigured);

  @override
  Future<void> signInWithEmail(String email, String password) async => _na();
  @override
  Future<SignUpOutcome> signUpWithEmail(String email, String password) async =>
      _na();
  @override
  Future<void> resetPassword(String email) async => _na();
  @override
  Future<void> signInWithGoogle() async => _na();
  @override
  Future<void> signInWithApple() async => _na();
  @override
  Future<void> signOut() async {}
  @override
  Future<void> deleteAccount() async => _na();
}
