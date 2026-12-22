import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/supabase_config.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../social/domain/friends_service.dart';
import '../../../legal/privacy_policy_screen.dart';
import '../../../legal/terms_screen.dart';
import 'verify_email_screen.dart';
import '../../../../core/l10n.dart';
import '../../../../core/widgets/app_text_field.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _loading = false;
  bool _termsAccepted = false;
  bool _ageConfirmed = false;
  String? _error;

  Future<void> _register() async {
  final username = _usernameController.text.trim().toLowerCase();
  if (!FriendsService.usernamePattern.hasMatch(username)) {
    setState(() => _error =
        t('Benutzername: 3–20 Zeichen, nur Kleinbuchstaben, Zahlen und _.', 'Username: 3–20 characters, only lowercase letters, numbers and _.'));
    return;
  }
  if (_passwordController.text != _confirmController.text) {
    setState(() => _error = t('Passwörter stimmen nicht überein.', 'Passwords do not match.'));
    return;
  }
  if (!_ageConfirmed) {
    setState(() => _error = t('Du musst mindestens 16 Jahre alt sein.', 'You must be at least 16 years old.'));
    return;
  }
  if (!_termsAccepted) {
    setState(() => _error = t('Bitte akzeptiere die Nutzungsbedingungen.', 'Please accept the terms of use.'));
    return;
  }
  if (_passwordController.text.length < 6) {
    setState(() => _error = t('Passwort muss mind. 6 Zeichen haben.', 'Password must be at least 6 characters.'));
    return;
  }

  setState(() {
    _loading = true;
    _error = null;
  });
  try {
    final available = await SupabaseConfig.client
        .rpc('username_available', params: {'name': username});
    if (available != true) {
      setState(() => _error = t('Der Benutzername @$username ist schon vergeben.', 'The username @$username is already taken.'));
      return;
    }
    final res = await SupabaseConfig.client.auth.signUp(
      email: _emailController.text.trim(),
      password: _passwordController.text,
      data: {
        'username': username, // Profil wird in Supabase automatisch angelegt
        'terms_version': TermsGate.version,
        'age_confirmed_16': true,
      },
    );
    // Supabase meldet bei bereits registrierter E-Mail (mit aktiver
    // Bestätigung) keinen Fehler, sondern einen User ohne Identitäten.
    if (res.user != null && (res.user!.identities?.isEmpty ?? false)) {
      setState(() => _error = t('Diese E-Mail wird bereits verwendet. Melde dich stattdessen an.', 'This email is already in use. Log in instead.'));
      return;
    }
    if (res.session != null) {
      await FriendsService.setUsername(username); // Absicherung
      if (mounted) Navigator.of(context).pop();
    } else {
      // E-Mail-Bestätigung aktiv → Code eingeben
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute(
        builder: (_) =>
            VerifyEmailScreen(email: _emailController.text.trim()),
      ));
    }
  } on AuthException catch (e) {
  final m = e.message.toLowerCase();
  setState(() => _error = m.contains('already registered') || m.contains('already exists')
      ? t('Diese E-Mail wird bereits verwendet. Melde dich stattdessen an.', 'This email is already in use. Log in instead.')
      : m.contains('rate limit') || m.contains('too many requests')
          ? t('Zu viele Versuche. Bitte kurz warten.', 'Too many attempts. Please wait a moment.')
          : m.contains('password')
              ? t('Passwort muss mindestens 6 Zeichen haben.', 'Password must be at least 6 characters.')
              : t('Registrierung fehlgeschlagen.', 'Sign-up failed.'));
} catch (e) {
  setState(() => _error = t('Unerwarteter Fehler.', 'Unexpected error.'));
} finally {
  if (mounted) setState(() => _loading = false);
}
}

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(backgroundColor: Colors.transparent),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 12),
                Text(
                  t('Konto erstellen', 'Create account'),
                  style: TextStyle(
                      color: AppColors.text,
                      fontSize: 24,
                      fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Text(
                  t('Starte deine Fitness-Reise', 'Start your fitness journey'),
                  style: TextStyle(color: AppColors.t54, fontSize: 14),
                ),
                const SizedBox(height: 32),
                _RegField(controller: _usernameController, hint: t('Benutzername', 'Username'), icon: Icons.alternate_email),
                Padding(
                  padding: EdgeInsets.only(top: 6, left: 4),
                  child: Text(t('Darüber finden dich Freunde. 3–20 Zeichen: a–z, 0–9, _', 'Friends find you by this. 3–20 characters: a–z, 0–9, _'),
                      style: TextStyle(color: AppColors.t38, fontSize: 11.5)),
                ),
                const SizedBox(height: 14),
                _RegField(controller: _emailController, hint: t('E-Mail', 'Email'), icon: Icons.email_outlined),
                const SizedBox(height: 14),
                _RegField(controller: _passwordController, hint: t('Passwort', 'Password'), icon: Icons.lock_outline, obscure: true),
                const SizedBox(height: 14),
                _RegField(controller: _confirmController, hint: t('Passwort bestätigen', 'Confirm password'), icon: Icons.lock_outline, obscure: true),
                if (_error != null) ...[
                  const SizedBox(height: 14),
                  Text(_error!, style: const TextStyle(color: Colors.redAccent, fontSize: 13)),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    Checkbox(
                      value: _ageConfirmed,
                      activeColor: const Color(0xFF8E2DE2),
                      onChanged: (v) => setState(() => _ageConfirmed = v ?? false),
                    ),
                    Expanded(
                      child: Text(t('Ich bin mindestens 16 Jahre alt.', 'I am at least 16 years old.'),
                          style: TextStyle(color: AppColors.t54, fontSize: 12.5)),
                    ),
                  ],
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Checkbox(
                      value: _termsAccepted,
                      activeColor: const Color(0xFF8E2DE2),
                      onChanged: (v) => setState(() => _termsAccepted = v ?? false),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Wrap(
                          children: [
                            Text(t('Ich akzeptiere die ', 'I accept the '),
                                style: TextStyle(color: AppColors.t54, fontSize: 12.5)),
                            GestureDetector(
                              onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute(builder: (_) => const TermsScreen())),
                              child: Text(t('Nutzungsbedingungen', 'terms of use'),
                                  style: TextStyle(
                                      color: AppColors.t70,
                                      fontSize: 12.5,
                                      decoration: TextDecoration.underline)),
                            ),
                            Text(t(' und habe die ', ' and have read the '),
                                style: TextStyle(color: AppColors.t54, fontSize: 12.5)),
                            GestureDetector(
                              onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute(builder: (_) => const PrivacyPolicyScreen())),
                              child: Text(t('Datenschutzerklärung', 'privacy policy'),
                                  style: TextStyle(
                                      color: AppColors.t70,
                                      fontSize: 12.5,
                                      decoration: TextDecoration.underline)),
                            ),
                            Text(t(' gelesen.', '.'),
                                style: TextStyle(color: AppColors.t54, fontSize: 12.5)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                SizedBox(
                  height: 56,
                  child: ElevatedButton(
                    onPressed: _loading ? null : _register,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF8E2DE2),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    child: _loading
                        ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : Text(t('Registrieren', 'Sign up'), style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RegField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final bool obscure;

  const _RegField({required this.controller, required this.hint, required this.icon, this.obscure = false});

  @override
  Widget build(BuildContext context) => AppTextField(
        controller: controller,
        hint: hint,
        icon: icon,
        obscure: obscure,
      );
}
