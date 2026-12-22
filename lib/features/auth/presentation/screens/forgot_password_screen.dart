import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/l10n.dart';
import '../../../../core/widgets/app_text_field.dart';

/// Passwort zurücksetzen per Code aus der E-Mail.
/// Funktioniert ohne Deep-Link: Code in der App eingeben, neues Passwort setzen.
/// Voraussetzung in Supabase: Mail-Vorlage "Reset Password" enthält {{ .Token }}.
class ForgotPasswordScreen extends StatefulWidget {
  final String? initialEmail;
  const ForgotPasswordScreen({super.key, this.initialEmail});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  late final _emailCtrl = TextEditingController(text: widget.initialEmail ?? '');
  final _codeCtrl = TextEditingController();
  final _pwCtrl = TextEditingController();
  final _pw2Ctrl = TextEditingController();
  bool _codeSent = false;
  bool _loading = false;
  String? _error;

  SupabaseClient get _c => Supabase.instance.client;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _codeCtrl.dispose();
    _pwCtrl.dispose();
    _pw2Ctrl.dispose();
    super.dispose();
  }

  Future<void> _sendCode() async {
    final email = _emailCtrl.text.trim();
    if (!email.contains('@')) {
      setState(() => _error = t('Bitte eine gültige E-Mail eingeben.', 'Please enter a valid email.'));
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await _c.auth.resetPasswordForEmail(email);
      setState(() => _codeSent = true);
    } on AuthException catch (e) {
      final m = e.message.toLowerCase();
      setState(() => _error = m.contains('rate') || m.contains('too many')
          ? t('Zu viele Versuche. Bitte kurz warten.', 'Too many attempts. Please wait a moment.')
          : t('Senden fehlgeschlagen. Bitte später nochmal versuchen.', 'Sending failed. Please try again later.'));
    } catch (_) {
      setState(() => _error = t('Unerwarteter Fehler.', 'Unexpected error.'));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resetPassword() async {
    final code = _codeCtrl.text.trim();
    if (code.length < 6) {
      setState(() => _error = t('Bitte den Code aus der E-Mail eingeben.', 'Please enter the code from the email.'));
      return;
    }
    if (_pwCtrl.text.length < 6) {
      setState(() => _error = t('Passwort muss mindestens 6 Zeichen haben.', 'Password must be at least 6 characters.'));
      return;
    }
    if (_pwCtrl.text != _pw2Ctrl.text) {
      setState(() => _error = t('Passwörter stimmen nicht überein.', 'Passwords do not match.'));
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await _c.auth.verifyOTP(
        email: _emailCtrl.text.trim(),
        token: code,
        type: OtpType.recovery,
      );
      await _c.auth.updateUser(UserAttributes(password: _pwCtrl.text));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(t('Passwort geändert – du bist jetzt angemeldet.', 'Password changed – you are now logged in.'))));
      Navigator.of(context).pop();
    } on AuthException catch (e) {
      final m = e.message.toLowerCase();
      setState(() => _error = m.contains('expired') || m.contains('invalid')
          ? t('Code ungültig oder abgelaufen. Fordere einen neuen an.', 'Code invalid or expired. Request a new one.')
          : t('Zurücksetzen fehlgeschlagen.', 'Reset failed.'));
    } catch (_) {
      setState(() => _error = t('Unerwarteter Fehler.', 'Unexpected error.'));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _field(TextEditingController c, String hint, IconData icon,
          {bool obscure = false, TextInputType? type}) =>
      AppTextField(
          controller: c, hint: hint, icon: icon, obscure: obscure, keyboardType: type);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(backgroundColor: Colors.transparent),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(t('Passwort vergessen', 'Forgot password'),
                  style: TextStyle(
                      color: AppColors.text,
                      fontSize: 24,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Text(
                _codeSent
                    ? t('Wir haben dir einen Code geschickt. Gib ihn hier ein und wähle ein neues Passwort.', 'We sent you a code. Enter it here and choose a new password.')
                    : t('Gib deine E-Mail ein. Wir schicken dir einen Code zum Zurücksetzen.', 'Enter your email. We\'ll send you a code to reset your password.'),
                style: TextStyle(color: AppColors.t54, fontSize: 14),
              ),
              const SizedBox(height: 28),
              _field(_emailCtrl, t('E-Mail', 'Email'), Icons.email_outlined,
                  type: TextInputType.emailAddress),
              if (_codeSent) ...[
                const SizedBox(height: 14),
                const SpamHint(),
                const SizedBox(height: 14),
                _field(_codeCtrl, t('Code aus der E-Mail', 'Code from the email'), Icons.pin_outlined,
                    type: TextInputType.number),
                const SizedBox(height: 14),
                _field(_pwCtrl, t('Neues Passwort', 'New password'), Icons.lock_outline,
                    obscure: true),
                const SizedBox(height: 14),
                _field(_pw2Ctrl, t('Neues Passwort bestätigen', 'Confirm new password'), Icons.lock_outline,
                    obscure: true),
              ],
              if (_error != null) ...[
                const SizedBox(height: 14),
                Text(_error!,
                    style: const TextStyle(color: Colors.redAccent, fontSize: 13)),
              ],
              const SizedBox(height: 28),
              SizedBox(
                height: 56,
                child: ElevatedButton(
                  onPressed:
                      _loading ? null : (_codeSent ? _resetPassword : _sendCode),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF8E2DE2),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                  child: _loading
                      ? SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : Text(_codeSent ? t('Passwort ändern', 'Change password') : t('Code senden', 'Send code'),
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16)),
                ),
              ),
              if (_codeSent)
                TextButton(
                  onPressed: _loading ? null : _sendCode,
                  child: Text(t('Code erneut senden', 'Resend code'),
                      style: TextStyle(color: AppColors.t54)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
