// auth_repository_impl.dart — Firebase Auth implementation
// REQUIREMENTS.md §3.5: User Accounts & Auth
// REQUIREMENTS.md §5: Tech Stack (Firebase Auth, Google Sign-in)

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/app_config.dart';
import '../domain/auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return SupabaseAuthRepositoryImpl(
    supabaseClient: Supabase.instance.client,
    googleSignIn: GoogleSignIn(
      serverClientId: AppConfig.googleWebClientId.isNotEmpty
          ? AppConfig.googleWebClientId
          : null,
    ),
  );
});

/// Watches auth state changes and exposes current user
final authStateProvider = StreamProvider<User?>((ref) {
  return ref.watch(authRepositoryProvider).authStateChanges.map((state) => state.session?.user);
});

class SupabaseAuthRepositoryImpl implements AuthRepository {
  final SupabaseClient _supabaseClient;
  final GoogleSignIn _googleSignIn;

  SupabaseAuthRepositoryImpl({
    required SupabaseClient supabaseClient,
    required GoogleSignIn googleSignIn,
  })  : _supabaseClient = supabaseClient,
        _googleSignIn = googleSignIn;

  @override
  Stream<AuthState> get authStateChanges => _supabaseClient.auth.onAuthStateChange;

  @override
  User? get currentUser => _supabaseClient.auth.currentUser;

  @override
  Future<AuthResponse> signInWithGoogle() async {
    final googleUser = await _googleSignIn.signIn();
    if (googleUser == null) {
      throw const AuthException('Google sign-in was cancelled by the user.');
    }

    final googleAuth = await googleUser.authentication;
    if (googleAuth.idToken == null || googleAuth.accessToken == null) {
      throw const AuthException('Missing Google Auth Token');
    }

    return _supabaseClient.auth.signInWithIdToken(
      provider: OAuthProvider.google,
      idToken: googleAuth.idToken!,
      accessToken: googleAuth.accessToken!,
    );
  }

  @override
  Future<AuthResponse> signInWithEmail({
    required String email,
    required String password,
  }) {
    return _supabaseClient.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
  }

  @override
  Future<AuthResponse> createAccountWithEmail({
    required String email,
    required String password,
    required String displayName,
  }) async {
    return _supabaseClient.auth.signUp(
      email: email.trim(),
      password: password,
      data: {'display_name': displayName},
    );
  }

  @override
  Future<void> signOut() async {
    await Future.wait([
      _supabaseClient.auth.signOut(),
      _googleSignIn.signOut(),
    ]);
  }

  @override
  Future<void> sendPasswordResetEmail(String email) {
    return _supabaseClient.auth.resetPasswordForEmail(email.trim());
  }
}
