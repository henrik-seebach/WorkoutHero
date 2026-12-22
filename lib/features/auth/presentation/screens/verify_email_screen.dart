import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/l10n.dart';
import '../../../../core/widgets/app_text_field.dart';

/// E-Mail bestätigen per Code (nach der Registrierung oder
/// beim Login mit unbestätigter Adresse). Danach ist der Nutzer angemeldet.
/// Voraussetzung in Supabase: Mail-Vorlage "Confirm signup" enthält {{ .Token }}.
class VerifyEmailScreen extends StatefulWidget {
  final String email;
  const VerifyEmailScreen({super.key, required this.email});

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  final _codeCtrl = TextEditingController();
  bool _loading = false;
  String? _error;
  String? _info;

  SupabaseClient get _c => Supabase.instance.client;

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    final code = _codeCtrl.text.trim();
    if (code.length < 6) {
      setState(() => _error = t('Bitte den Code aus der E-Mail eingeben.',
          'Please enter the code from the email.'));
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
      _info = null;
    });
    try {
      await _c.auth.verifyOTP(
        email: widget.email,
        token: code,
        type: OtpType.signup,
      );
      if (!mounted) return;
      // Angemeldet → alle Auth-Seiten schließen, AuthGate übernimmt
      Navigator.of(context).popUntil((r) => r.isFirst);
    } on AuthException catch (e) {
      final m = e.message.toLowerCase();
      setState(() => _error = m.contains('expired') || m.contains('invalid')
          ? t('Code ungültig oder abgelaufen. Fordere einen neuen an.',
              'Code invalid or expired. Request a new one.')
          : t('Bestätigung fehlgeschlagen.', 'Verification failed.'));
    } catch (_) {
      setState(() => _error = t('Unerwarteter Fehler.', 'Unexpected error.'));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resend() async {
    setState(() {
      _loading = true;
      _error = null;
      _info = null;
    });
    try {
      await _c.auth.resend(type: OtpType.signup, email: widget.email);
      setState(() => _info = t('Neuer Code wurde verschickt.', 'A new code has been sent.'));
    } on AuthException catch (e) {
      final m = e.message.toLowerCase();
      setState(() => _error = m.contains('rate') || m.contains('seconds')
          ? t('Bitte kurz warten, bevor du einen neuen Code anforderst.',
              'Please wait a moment before requesting a new code.')
          : t('Senden fehlgeschlagen.', 'Sending failed.'));
    } catch (_) {
      setState(() => _error = t('Unerwarteter Fehler.', 'Unexpected error.'));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D12),
      appBar: AppBar(backgroundColor: Colors.transparent),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.mark_email_read_outlined,
                  color: Colors.cyanAccent, size: 56),
              const SizedBox(height: 16),
              Text(t('E-Mail bestätigen', 'Confirm your email'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text(
                t('Wir haben einen Bestätigungscode an ${widget.email} geschickt.',
                    'We sent a confirmation code to ${widget.email}.'),
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white54, fontSize: 14),
              ),
              const SizedBox(height: 16),
              const SpamHint(),
              const SizedBox(height: 20),
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF17171F),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white12),
                ),
                child: TextField(
                  controller: _codeCtrl,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  maxLength: 10,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: Colors.white, fontSize: 26, letterSpacing: 8),
                  decoration: const InputDecoration(
                    counterText: '',
                    hintText: 'Code',
                    hintStyle: TextStyle(color: Colors.white24, letterSpacing: 8),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(vertical: 16),
                  ),
                  onSubmitted: (_) => _verify(),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 14),
                Text(_error!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.redAccent, fontSize: 13)),
              ],
              if (_info != null) ...[
                const SizedBox(height: 14),
                Text(_info!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.greenAccent, fontSize: 13)),
              ],
              const SizedBox(height: 28),
              SizedBox(
                height: 56,
                child: ElevatedButton(
                  onPressed: _loading ? null : _verify,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF8E2DE2),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                  child: _loading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : Text(t('Bestätigen', 'Confirm'),
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16)),
                ),
              ),
              TextButton(
                onPressed: _loading ? null : _resend,
                child: Text(t('Code erneut senden', 'Resend code'),
                    style: const TextStyle(color: Colors.white54)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
