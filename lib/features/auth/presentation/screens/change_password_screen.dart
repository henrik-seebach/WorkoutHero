import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/l10n.dart';
import '../../../../core/widgets/app_text_field.dart';

/// Passwort ändern, wenn man angemeldet ist (aktuelles Passwort zur Sicherheit).
class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _currentCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _loading = false;
  String? _error;

  SupabaseClient get _c => Supabase.instance.client;

  @override
  void dispose() {
    _currentCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_currentCtrl.text.isEmpty) {
      setState(() => _error = t('Bitte dein aktuelles Passwort eingeben.', 'Please enter your current password.'));
      return;
    }
    if (_newCtrl.text.length < 6) {
      setState(() => _error = t('Das neue Passwort muss mindestens 6 Zeichen haben.', 'The new password must be at least 6 characters.'));
      return;
    }
    if (_newCtrl.text != _confirmCtrl.text) {
      setState(() => _error = t('Passwörter stimmen nicht überein.', 'Passwords do not match.'));
      return;
    }
    if (_newCtrl.text == _currentCtrl.text) {
      setState(() => _error = t('Das neue Passwort ist dasselbe wie das alte.', 'The new password is the same as the old one.'));
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final email = _c.auth.currentUser?.email ?? '';
      try {
        await _c.auth.signInWithPassword(email: email, password: _currentCtrl.text);
      } on AuthException {
        setState(() => _error = t('Aktuelles Passwort ist falsch.', 'Current password is wrong.'));
        return;
      }
      await _c.auth.updateUser(UserAttributes(password: _newCtrl.text));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(t('Passwort geändert.', 'Password changed.'))));
      Navigator.of(context).pop();
    } on AuthException catch (e) {
      final m = e.message.toLowerCase();
      setState(() => _error = m.contains('weak') || m.contains('short')
          ? t('Das Passwort ist zu schwach.', 'The password is too weak.')
          : t('Ändern fehlgeschlagen.', 'Change failed.'));
    } catch (_) {
      setState(() => _error = t('Unerwarteter Fehler.', 'Unexpected error.'));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _field(TextEditingController c, String hint) => AppTextField(
      controller: c, hint: hint, icon: Icons.lock_outline, obscure: true);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(t('Passwort ändern', 'Change password')),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(28, 8, 28, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _field(_currentCtrl, t('Aktuelles Passwort', 'Current password')),
              const SizedBox(height: 14),
              _field(_newCtrl, t('Neues Passwort', 'New password')),
              const SizedBox(height: 14),
              _field(_confirmCtrl, t('Neues Passwort bestätigen', 'Confirm new password')),
              if (_error != null) ...[
                const SizedBox(height: 14),
                Text(_error!, style: const TextStyle(color: Colors.redAccent, fontSize: 13)),
              ],
              const SizedBox(height: 28),
              SizedBox(
                height: 56,
                child: ElevatedButton(
                  onPressed: _loading ? null : _save,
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
                      : Text(t('Passwort ändern', 'Change password'),
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
