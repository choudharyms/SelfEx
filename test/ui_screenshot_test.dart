import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:selfex/features/auth/presentation/auth_screen.dart';
import 'package:selfex/features/auth/domain/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:selfex/features/auth/data/auth_repository_impl.dart';

class MockAuthRepository implements AuthRepository {
  @override Stream<AuthState> get authStateChanges => const Stream.empty();
  @override User? get currentUser => null;
  @override Future<AuthResponse> signInWithGoogle() async => throw UnimplementedError();
  @override Future<AuthResponse> signInWithEmail({required String email, required String password}) async => throw UnimplementedError();
  @override Future<AuthResponse> createAccountWithEmail({required String email, required String password, required String displayName}) async => throw UnimplementedError();
  @override Future<void> signOut() async {}
  @override Future<void> sendPasswordResetEmail(String email) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    // Fonts disabled for screenshot generation
  });

  testWidgets('Generate Auth Screen Screenshot', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(MockAuthRepository()),
        ],
        child: const MaterialApp(
          debugShowCheckedModeBanner: false,
          home: AuthScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle(const Duration(seconds: 2));

    await expectLater(
      find.byType(AuthScreen),
      matchesGoldenFile('screenshots/auth_screen.png'),
    );
  });
}
