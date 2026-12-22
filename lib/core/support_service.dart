import 'package:flutter/material.dart';
import 'theme/app_colors.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'l10n.dart';

/// Kontakt / Feedback. Nachrichten landen in Supabase in der Tabelle
/// `user_messages` (Dashboard → Table Editor).
class SupportService {
  /// Öffentliche Support-Adresse – vor dem Store-Release ggf. anpassen.
  static const supportEmail = 'workoutherosupport@gmail.com';
  static const appVersion = '1.0.2';

  static Future<void> send({
    required String type, // 'exercise_request' | 'feedback' | 'bug'
    required String message,
  }) async {
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    await client.from('user_messages').insert({
      'user_id': user?.id,
      'email': user?.email,
      'type': type,
      'message': message.trim(),
      'app_version': appVersion,
    });
  }

  /// Nutzer melden (Profilbild, Benutzername, Verhalten).
  static Future<void> report({
    required String reportedUserId,
    required String message,
  }) async {
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    await client.from('user_messages').insert({
      'user_id': user?.id,
      'email': user?.email,
      'type': 'report',
      'message': message.trim(),
      'reported_user': reportedUserId,
      'app_version': appVersion,
    });
  }

  /// Dialog mit Textfeld; gibt true zurück, wenn gesendet wurde.
  static Future<bool> showMessageDialog(
    BuildContext context, {
    required String type,
    required String title,
    required String hint,
    String? intro,
  }) async {
    final controller = TextEditingController();
    final messenger = ScaffoldMessenger.of(context);

    final text = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(title, style: TextStyle(color: AppColors.text)),
        content: SingleChildScrollView(
          child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (intro != null) ...[
              Text(intro,
                  style: TextStyle(color: AppColors.t54, fontSize: 13)),
              const SizedBox(height: 12),
            ],
            TextField(
              controller: controller,
              autofocus: true,
              maxLines: 4,
              minLines: 3,
              maxLength: 2000,
              style: TextStyle(color: AppColors.text),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: TextStyle(color: AppColors.t38),
                filled: true,
                fillColor: AppColors.bg,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(t('Abbrechen', 'Cancel'))),
          TextButton(
              onPressed: () => Navigator.pop(ctx, controller.text),
              child: Text(t('Senden', 'Send'))),
        ],
      ),
    );

    if (text == null || text.trim().isEmpty) return false;
    try {
      await send(type: type, message: text);
      messenger.showSnackBar(
          SnackBar(content: Text(t('Danke! Deine Nachricht wurde gesendet.', 'Thanks! Your message has been sent.'))));
      return true;
    } catch (e) {
      debugPrint(t('Senden fehlgeschlagen: $e', 'Sending failed: $e'));
      messenger.showSnackBar(SnackBar(
          content: Text(t('Senden fehlgeschlagen. Bitte später nochmal versuchen.', 'Sending failed. Please try again later.'))));
      return false;
    }
  }

  static Future<void> copyEmail(BuildContext context) async {
    await Clipboard.setData(const ClipboardData(text: supportEmail));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(t('E-Mail-Adresse kopiert', 'Email address copied'))));
    }
  }
}
