// auth_screen.dart — Selfex sign-in screen
// PRD.md §5.1: First-time onboarding & auth
// PRD.md §6.2: Color palette, dark vault aesthetic
// REQUIREMENTS.md §3.5: AUTH-01, AUTH-02, AUTH-05

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../data/auth_repository_impl.dart';
import 'widgets/auth_button.dart';
import 'widgets/breathing_logo.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  bool _showEmailForm = false;
  bool _isSignUp = false;
  bool _isLoading = false;
  String? _errorMessage;

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _displayNameController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _displayNameController.dispose();
    super.dispose();
  }

  Future<void> _signInWithGoogle() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final repo = ref.read(authRepositoryProvider);
      await repo.signInWithGoogle();
      if (mounted) context.go(AppRoutes.camera);
    } catch (e) {
      setState(() => _errorMessage = _friendlyError(e));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _submitEmailForm() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final repo = ref.read(authRepositoryProvider);
      if (_isSignUp) {
        await repo.createAccountWithEmail(
          email: _emailController.text,
          password: _passwordController.text,
          displayName: _displayNameController.text,
        );
      } else {
        await repo.signInWithEmail(
          email: _emailController.text,
          password: _passwordController.text,
        );
      }
      if (mounted) context.go(AppRoutes.camera);
    } catch (e) {
      setState(() => _errorMessage = _friendlyError(e));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _friendlyError(Object e) {
    if (e is AuthException) {
      return e.message;
    }
    return 'Something went wrong. Please try again.';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 60),

              // Breathing cloud logo
              const Center(child: BreathingLogo(size: 80))
                  .animate()
                  .fadeIn(duration: 800.ms)
                  .scale(begin: const Offset(0.8, 0.8), duration: 800.ms, curve: Curves.easeOutCubic),

              const SizedBox(height: 40),

              // Headline
              Text(
                'Your memories,\nforever in the cloud.',
                style: SelfexTextStyles.authHeadline(context),
              )
                  .animate()
                  .fadeIn(delay: 200.ms, duration: 600.ms)
                  .slideY(begin: 0.2, duration: 600.ms, curve: Curves.easeOutCubic),

              const SizedBox(height: 8),

              Text(
                'Private. Personal. Always there.',
                style: SelfexTextStyles.caption(context),
              )
                  .animate()
                  .fadeIn(delay: 350.ms, duration: 600.ms),

              const SizedBox(height: 48),

              // Auth buttons
              if (!_showEmailForm) ...[
                AuthButton(
                  id: 'btn_google_signin',
                  label: 'Continue with Google',
                  icon: Icons.g_mobiledata_rounded,
                  onTap: _isLoading ? null : _signInWithGoogle,
                  isLoading: _isLoading,
                ).animate().fadeIn(delay: 450.ms, duration: 500.ms),

                const SizedBox(height: 12),

                AuthButton(
                  id: 'btn_email_signin',
                  label: 'Continue with Email',
                  icon: Icons.mail_outline_rounded,
                  onTap: () => setState(() => _showEmailForm = true),
                  outlined: true,
                ).animate().fadeIn(delay: 550.ms, duration: 500.ms),
              ] else ...[
                _EmailForm(
                  formKey: _formKey,
                  emailController: _emailController,
                  passwordController: _passwordController,
                  displayNameController: _displayNameController,
                  isSignUp: _isSignUp,
                  isLoading: _isLoading,
                  onSubmit: _submitEmailForm,
                  onToggleMode: () => setState(() => _isSignUp = !_isSignUp),
                  onBack: () => setState(() {
                    _showEmailForm = false;
                    _errorMessage = null;
                  }),
                ).animate().fadeIn(duration: 300.ms),
              ],

              if (_errorMessage != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: context.colors.error.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: context.colors.error.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.error_outline, color: context.colors.error, size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: SelfexTextStyles.caption(context).copyWith(
                            color: context.colors.error,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 48),

              // Privacy note
              Center(
                child: Text(
                  'All memories are private by default. 🔒',
                  style: SelfexTextStyles.caption(context),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmailForm extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final TextEditingController displayNameController;
  final bool isSignUp;
  final bool isLoading;
  final VoidCallback onSubmit;
  final VoidCallback onToggleMode;
  final VoidCallback onBack;

  const _EmailForm({
    required this.formKey,
    required this.emailController,
    required this.passwordController,
    required this.displayNameController,
    required this.isSignUp,
    required this.isLoading,
    required this.onSubmit,
    required this.onToggleMode,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Back button
          GestureDetector(
            onTap: onBack,
            child: Row(
              children: [
                Icon(Icons.arrow_back_ios_new_rounded, size: 14, color: context.colors.textSecondary),
                const SizedBox(width: 4),
                Text('Back', style: SelfexTextStyles.caption(context)),
              ],
            ),
          ),
          const SizedBox(height: 20),

          if (isSignUp)
            TextFormField(
              key: const Key('field_display_name'),
              controller: displayNameController,
              decoration: const InputDecoration(labelText: 'Name'),
              textCapitalization: TextCapitalization.words,
              validator: (v) => v?.isEmpty == true ? 'Enter your name' : null,
            ),
          if (isSignUp) const SizedBox(height: 12),

          TextFormField(
            key: const Key('field_email'),
            controller: emailController,
            decoration: const InputDecoration(labelText: 'Email'),
            keyboardType: TextInputType.emailAddress,
            validator: (v) => v?.contains('@') == true ? null : 'Enter a valid email',
          ),
          const SizedBox(height: 12),

          TextFormField(
            key: const Key('field_password'),
            controller: passwordController,
            decoration: const InputDecoration(labelText: 'Password'),
            obscureText: true,
            validator: (v) => (v?.length ?? 0) >= 6 ? null : 'Minimum 6 characters',
          ),
          const SizedBox(height: 24),

          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              key: Key(isSignUp ? 'btn_create_account' : 'btn_sign_in'),
              onPressed: isLoading ? null : onSubmit,
              child: isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(isSignUp ? 'Create Account' : 'Sign In'),
            ),
          ),
          const SizedBox(height: 16),

          Center(
            child: GestureDetector(
              key: Key(isSignUp ? 'link_go_signin' : 'link_go_signup'),
              onTap: onToggleMode,
              child: Text(
                isSignUp
                    ? 'Already have an account? Sign in'
                    : "Don't have an account? Sign up",
                style: SelfexTextStyles.caption(context).copyWith(
                  color: context.colors.accent,
                  decoration: TextDecoration.underline,
                  decorationColor: context.colors.accent,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
