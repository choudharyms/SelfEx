// auth_repository.dart — Auth domain interface
// REQUIREMENTS.md §3.5: User Accounts & Auth (AUTH-01 through AUTH-06)

import 'package:supabase_flutter/supabase_flutter.dart';

abstract class AuthRepository {
  /// Stream of auth state changes
  Stream<AuthState> get authStateChanges;

  /// Currently signed-in user (null if not authenticated)
  User? get currentUser;

  /// Sign in with Google
  Future<AuthResponse> signInWithGoogle();

  /// Sign in with email and password
  Future<AuthResponse> signInWithEmail({
    required String email,
    required String password,
  });

  /// Create a new account with email and password
  Future<AuthResponse> createAccountWithEmail({
    required String email,
    required String password,
    required String displayName,
  });

  /// Sign out — clears session, preserves local queue
  Future<void> signOut();

  /// Send password reset email
  Future<void> sendPasswordResetEmail(String email);
}
