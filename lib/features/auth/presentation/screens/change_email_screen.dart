import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/l10n.dart';
import '../../../../core/widgets/app_text_field.dart';

/// E-Mail-Adresse ändern:
/// 1. aktuelles Passwort + neue E-Mail eingeben (Passwort schützt vor Fremdzugriff)
/// 2. Code aus der Mail an die NEUE Adresse eingeben
/// Voraussetzung in Supabase: Vorlage "Change Email Address" enthält {{ .Token }},
/// "Secure email change" ist aus (sonst müssten beide Adressen bestätigen).
class ChangeEmailScreen extends StatefulWidget {
  const ChangeEmailScreen({super.key});

  @override
  State<ChangeEmailScreen> createState() => _ChangeEmailScreenState();
}

class _ChangeEmailScreenState extends State<ChangeEmailScreen> {
  final _pwCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();
  bool _codeSent = false;
  bool _loading = false;
  String? _error;
  String? _info;

  SupabaseClient get _c => Supabase.instance.client;
  String get _currentEmail => _c.auth.currentUser?.email ?? '';

  @override
  void dispose() {
    _pwCtrl.dispose();
    _emailCtrl.dispose();
    _codeCtrl.dispose();
    super.dispose();
  }

  void _setError(String de, String en) => setState(() {
        _error = t(de, en);
        _info = null;
      });

  Future<void> _requestChange() async {
    final newEmail = _emailCtrl.text.trim().toLowerCase();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(newEmail)) {
      _setError('Bitte eine gültige E-Mail eingeben.', 'Please enter a valid email.');
      return;
    }
    if (newEmail == _currentEmail.toLowerCase()) {
      _setError('Das ist schon deine aktuelle E-Mail.', 'That is already your current email.');
      return;
    }
    if (_pwCtrl.text.isEmpty) {
      _setError('Bitte dein aktuelles Passwort eingeben.', 'Please enter your current password.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
      _info = null;
    });
    try {
      // Passwort prüfen
      try {
        await _c.auth.signInWithPassword(email: _currentEmail, password: _pwCtrl.text);
      } on AuthException {
        _setError('Passwort ist falsch.', 'Wrong password.');
        return;
      }
      await _c.auth.updateUser(UserAttributes(email: newEmail));
      setState(() => _codeSent = true);
    } on AuthException catch (e) {
      final m = e.message.toLowerCase();
      if (m.contains('already') || m.contains('registered') || m.contains('exists')) {
        _setError('Diese E-Mail wird bereits von einem anderen Konto verwendet.',
            'This email is already used by another account.');
      } else if (m.contains('rate') || m.contains('seconds')) {
        _setError('Bitte kurz warten und nochmal versuchen.', 'Please wait a moment and try again.');
      } else {
        _setError('Änderung fehlgeschlagen.', 'Change failed.');
      }
    } catch (_) {
      _setError('Unerwarteter Fehler.', 'Unexpected error.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _verify() async {
    final code = _codeCtrl.text.trim();
    if (code.length < 6) {
      _setError('Bitte den Code aus der E-Mail eingeben.', 'Please enter the code from the email.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await _c.auth.verifyOTP(
        email: _emailCtrl.text.trim().toLowerCase(),
        token: code,
        type: OtpType.emailChange,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(t('E-Mail-Adresse geändert.', 'Email address changed.'))));
      Navigator.of(context).pop(true);
    } on AuthException catch (e) {
      final m = e.message.toLowerCase();
      m.contains('expired') || m.contains('invalid')
          ? _setError('Code ungültig oder abgelaufen. Fordere einen neuen an.',
              'Code invalid or expired. Request a new one.')
          : _setError('Bestätigung fehlgeschlagen.', 'Verification failed.');
    } catch (_) {
      _setError('Unerwarteter Fehler.', 'Unexpected error.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _field(TextEditingController c, String hint, IconData icon,
      {bool obscure = false, TextInputType? type, bool big = false}) {
    if (!big) {
      return AppTextField(
          controller: c, hint: hint, icon: icon, obscure: obscure, keyboardType: type);
    }
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.t12),
      ),
      child: TextField(
        controller: c,
        obscureText: obscure,
        keyboardType: type,
        textAlign: big ? TextAlign.center : TextAlign.start,
        maxLength: big ? 10 : null,
        style: TextStyle(
            color: AppColors.text,
            fontSize: big ? 26 : 16,
            letterSpacing: big ? 8 : 0),
        decoration: InputDecoration(
          counterText: '',
          prefixIcon: big ? null : Icon(icon, color: AppColors.t38, size: 20),
          hintText: hint,
          hintStyle: TextStyle(color: AppColors.t38, letterSpacing: big ? 8 : 0),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final newEmail = _emailCtrl.text.trim();
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(t('E-Mail ändern', 'Change email')),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(28, 8, 28, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _codeSent
                    ? t('Wir haben einen Code an $newEmail geschickt. Gib ihn hier ein, um die Änderung abzuschließen.',
                        'We sent a code to $newEmail. Enter it here to complete the change.')
                    : t('Aktuell: $_currentEmail\nDu bekommst einen Bestätigungscode an die neue Adresse.',
                        'Current: $_currentEmail\nYou\'ll receive a confirmation code at the new address.'),
                style: TextStyle(color: AppColors.t54, fontSize: 14, height: 1.4),
              ),
              const SizedBox(height: 24),
              if (!_codeSent) ...[
                _field(_emailCtrl, t('Neue E-Mail', 'New email'), Icons.email_outlined,
                    type: TextInputType.emailAddress),
                const SizedBox(height: 14),
                _field(_pwCtrl, t('Aktuelles Passwort', 'Current password'), Icons.lock_outline,
                    obscure: true),
              ] else ...[
                const SpamHint(),
                const SizedBox(height: 14),
                _field(_codeCtrl, 'Code', Icons.pin_outlined,
                    type: TextInputType.number, big: true),
              ],
              if (_error != null) ...[
                const SizedBox(height: 14),
                Text(_error!, style: const TextStyle(color: Colors.redAccent, fontSize: 13)),
              ],
              if (_info != null) ...[
                const SizedBox(height: 14),
                Text(_info!, style: TextStyle(color: AppColors.green, fontSize: 13)),
              ],
              const SizedBox(height: 28),
              SizedBox(
                height: 56,
                child: ElevatedButton(
                  onPressed: _loading ? null : (_codeSent ? _verify : _requestChange),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF8E2DE2),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: _loading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : Text(_codeSent ? t('Bestätigen', 'Confirm') : t('Code senden', 'Send code'),
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                ),
              ),
              if (_codeSent)
                TextButton(
                  onPressed: _loading
                      ? null
                      : () async {
                          setState(() => _loading = true);
                          try {
                            await _c.auth.resend(
                                type: OtpType.emailChange,
                                email: _emailCtrl.text.trim().toLowerCase());
                            setState(() {
                              _info = t('Neuer Code wurde verschickt.', 'A new code has been sent.');
                              _error = null;
                            });
                          } catch (_) {
                            _setError('Bitte kurz warten, bevor du einen neuen Code anforderst.',
                                'Please wait a moment before requesting a new code.');
                          } finally {
                            if (mounted) setState(() => _loading = false);
                          }
                        },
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
