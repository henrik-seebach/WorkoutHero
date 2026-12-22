import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/supabase_config.dart';
import 'register_screen.dart';
import 'forgot_password_screen.dart';
import 'verify_email_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/l10n.dart';
import '../../../../core/widgets/app_text_field.dart';


class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _loading = false;
  String? _error;

  Future<void> _login() async {
  setState(() {
    _loading = true;
    _error = null;
  });
  try {
    await SupabaseConfig.client.auth.signInWithPassword(
      email: _emailController.text.trim(),
      password: _passwordController.text,
    );
  } on AuthException catch (e) {
  final m = e.message.toLowerCase();
  if (m.contains('email not confirmed')) {
    // Neuen Code schicken und direkt zur Code-Eingabe
    final email = _emailController.text.trim();
    try {
      await SupabaseConfig.client.auth.resend(type: OtpType.signup, email: email);
    } catch (_) {}
    if (mounted) {
      Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => VerifyEmailScreen(email: email)));
    }
    return;
  }
  setState(() => _error = m.contains('invalid login credentials')
      ? t('Ungültige Anmeldedaten. Bitte E-Mail und Passwort prüfen.', 'Invalid login details. Please check email and password.')
      : m.contains('email not confirmed')
          ? t('E-Mail-Adresse noch nicht bestätigt.', 'Email address not confirmed yet.')
          : m.contains('rate limit') || m.contains('too many requests')
              ? t('Zu viele Versuche. Bitte kurz warten.', 'Too many attempts. Please wait a moment.')
              : t('Anmeldung fehlgeschlagen.', 'Login failed.'));
} catch (e) {
  setState(() => _error = t('Unerwarteter Fehler.', 'Unexpected error.'));
} finally {
  if (mounted) setState(() => _loading = false);
}
}

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Center(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ShaderMask(
                    shaderCallback: (bounds) => LinearGradient(
                      colors: [AppColors.cyan, Color(0xFF8E2DE2)],
                    ).createShader(bounds),
                    child: Text(
                      'WORKOUT HERO',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                        color: AppColors.text,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    t('Willkommen zurück', 'Welcome back'),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.t54, fontSize: 14),
                  ),
                  const SizedBox(height: 40),
                  _AuthField(
                    controller: _emailController,
                    hint: t('E-Mail', 'Email'),
                    icon: Icons.email_outlined,
                    keyboardType: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 14),
                  _AuthField(
                    controller: _passwordController,
                    hint: t('Passwort', 'Password'),
                    icon: Icons.lock_outline,
                    obscure: true,
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 14),
                    Text(_error!,
                        style: const TextStyle(
                            color: Colors.redAccent, fontSize: 13)),
                  ],
                  const SizedBox(height: 28),
                  SizedBox(
                    height: 56,
                    child: ElevatedButton(
                      onPressed: _loading ? null : _login,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF8E2DE2),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: _loading
                          ? SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: AppColors.text),
                            )
                          : Text(t('Anmelden', 'Log in'),
                              style: TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 16)),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ForgotPasswordScreen(
                              initialEmail: _emailController.text.trim()),
                        ),
                      ),
                      child: Text(t('Passwort vergessen?', 'Forgot password?'),
                          style: TextStyle(color: AppColors.t54)),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: TextButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const RegisterScreen()),
                        );
                      },
                      child: Text(
                        t('Noch kein Konto? Jetzt registrieren', 'No account yet? Sign up now'),
                        style: TextStyle(color: AppColors.t54),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AuthField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final bool obscure;
  final TextInputType? keyboardType;

  const _AuthField({
    required this.controller,
    required this.hint,
    required this.icon,
    this.obscure = false,
    this.keyboardType,
  });

  @override
  Widget build(BuildContext context) => AppTextField(
        controller: controller,
        hint: hint,
        icon: icon,
        obscure: obscure,
        keyboardType: keyboardType,
      );
}
