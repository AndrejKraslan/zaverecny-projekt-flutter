import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/user_profile.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider(this._client) {
    _session = _client.auth.currentSession;
    _subscription = _client.auth.onAuthStateChange.listen(
      (data) {
        _session = data.session;
        notifyListeners();
      },
      onError: (Object error) => debugPrint('Chyba Supabase Auth: $error'),
    );
  }

  final SupabaseClient _client;
  late final StreamSubscription<AuthState> _subscription;
  Session? _session;

  bool get isLoggedIn => _session != null;

  User? get user => _session?.user;

  Future<void> signIn({required String email, required String password}) async {
    await _client.auth.signInWithPassword(email: email, password: password);
  }

  Future<bool> signUp({
    required String email,
    required String password,
    required bool locationConsent,
  }) async {
    final response = await _client.auth.signUp(
      email: email,
      password: password,
      data: {'suhlas_poloha': locationConsent},
    );

    final identities = response.user?.identities;
    if (identities != null && identities.isEmpty) {
      throw const AuthException(
        'Účet s týmto e-mailom už existuje.',
        code: 'user_already_exists',
      );
    }
    return response.session != null;
  }

  Future<void> signOut() => _client.auth.signOut();

  Future<UserProfile> loadProfile() async {
    final currentUser = _client.auth.currentUser;
    if (currentUser == null) {
      throw StateError('Používateľ nie je prihlásený.');
    }

    final row = await _client
        .from('profily')
        .select('id, vytvoreny, suhlas_poloha')
        .eq('id', currentUser.id)
        .maybeSingle();

    final email = currentUser.email ?? '';
    if (row == null) {
      return UserProfile(
        id: currentUser.id,
        email: email,
        createdAt: DateTime.tryParse(currentUser.createdAt),
      );
    }
    return UserProfile.fromJson(row, email: email);
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
