import 'package:flutter/material.dart';

import '../../../../core/l10n.dart';
import '../../../../core/support_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/friends_service.dart';

/// Melden und Blockieren (Google-Play-Richtlinie für Nutzerinhalte).
/// Beide Funktionen sind bewusst getrennt und klar beschriftet.
class SafetyActions {
  /// Bottom-Sheet mit „Melden“, „Blockieren“ und optional „Freund entfernen“.
  /// Gibt true zurück, wenn sich die Freundesliste geändert hat.
  static Future<bool> showSheet(
    BuildContext context,
    PublicProfile profile, {
    VoidCallback? onRemoveFriend,
  }) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
              child: Text('@${profile.username}',
                  style: TextStyle(
                      color: AppColors.text, fontWeight: FontWeight.bold, fontSize: 16)),
            ),
            if (onRemoveFriend != null)
              ListTile(
                leading: Icon(Icons.person_remove_outlined, color: AppColors.t70),
                title: Text(t('Freund entfernen', 'Remove friend'),
                    style: TextStyle(color: AppColors.text)),
                onTap: () => Navigator.pop(ctx, 'remove'),
              ),
            ListTile(
              leading: const Icon(Icons.flag_outlined, color: Colors.orange),
              title: Text(t('Melden', 'Report'), style: TextStyle(color: AppColors.text)),
              subtitle: Text(
                  t('Unangemessenes Profilbild, Benutzername oder Verhalten',
                      'Inappropriate profile picture, username or behavior'),
                  style: TextStyle(color: AppColors.t54, fontSize: 12)),
              onTap: () => Navigator.pop(ctx, 'report'),
            ),
            ListTile(
              leading: const Icon(Icons.block, color: Colors.redAccent),
              title: Text(t('Blockieren', 'Block'), style: TextStyle(color: AppColors.text)),
              subtitle: Text(
                  t('Ihr seht euch nicht mehr und könnt keine Anfragen schicken',
                      'You won\'t see each other and can\'t send requests'),
                  style: TextStyle(color: AppColors.t54, fontSize: 12)),
              onTap: () => Navigator.pop(ctx, 'block'),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (!context.mounted) return false;
    switch (action) {
      case 'remove':
        onRemoveFriend?.call();
        return false;
      case 'report':
        await report(context, profile);
        return false;
      case 'block':
        return block(context, profile);
    }
    return false;
  }

  static Future<void> report(BuildContext context, PublicProfile profile) async {
    final reasons = [
      t('Unangemessenes Profilbild', 'Inappropriate profile picture'),
      t('Unangemessener Benutzername', 'Inappropriate username'),
      t('Belästigung oder Spam', 'Harassment or spam'),
      t('Sonstiges', 'Other'),
    ];
    var selected = reasons.first;
    final ctrl = TextEditingController();
    final send = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          backgroundColor: AppColors.surface,
          title: Text(t('@${profile.username} melden', 'Report @${profile.username}'),
              style: TextStyle(color: AppColors.text)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RadioGroup<String>(
                  groupValue: selected,
                  onChanged: (v) => setD(() => selected = v ?? selected),
                  child: Column(
                    children: [
                      for (final r in reasons)
                        RadioListTile<String>(
                          value: r,
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          activeColor: AppColors.purple,
                          title: Text(r, style: TextStyle(color: AppColors.text)),
                        ),
                    ],
                  ),
                ),
                TextField(
                  controller: ctrl,
                  maxLines: 3,
                  maxLength: 500,
                  style: TextStyle(color: AppColors.text),
                  decoration: InputDecoration(
                    hintText: t('Details (optional)', 'Details (optional)'),
                    hintStyle: TextStyle(color: AppColors.t38),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(t('Abbrechen', 'Cancel'))),
            TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(t('Melden', 'Report'),
                    style: const TextStyle(color: Colors.orange))),
          ],
        ),
      ),
    );
    final details = ctrl.text.trim();
    ctrl.dispose();
    if (send != true || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await SupportService.report(
        reportedUserId: profile.id,
        message: details.isEmpty ? selected : '$selected\n\n$details',
      );
      messenger.showSnackBar(SnackBar(
          content: Text(t('Danke! Wir prüfen die Meldung so schnell wie möglich.',
              'Thanks! We\'ll review the report as soon as possible.'))));
    } catch (_) {
      messenger.showSnackBar(SnackBar(
          content: Text(t('Melden fehlgeschlagen. Bitte versuch es später nochmal.',
              'Report failed. Please try again later.'))));
    }
  }

  /// Gibt true zurück, wenn blockiert wurde.
  static Future<bool> block(BuildContext context, PublicProfile profile) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(t('@${profile.username} blockieren?', 'Block @${profile.username}?'),
            style: TextStyle(color: AppColors.text)),
        content: Text(
          t('Ihr seid dann keine Freunde mehr, könnt euch nicht mehr finden und keine Anfragen schicken. Du kannst das in den Einstellungen rückgängig machen.',
              'You will no longer be friends, can\'t find each other and can\'t send requests. You can undo this in the settings.'),
          style: TextStyle(color: AppColors.t70),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(t('Abbrechen', 'Cancel'))),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(t('Blockieren', 'Block'),
                  style: const TextStyle(color: Colors.redAccent))),
        ],
      ),
    );
    if (ok != true || !context.mounted) return false;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await FriendsService.block(profile.id);
      messenger.showSnackBar(SnackBar(
          content: Text(t('@${profile.username} wurde blockiert.', '@${profile.username} has been blocked.'))));
      return true;
    } catch (_) {
      messenger.showSnackBar(SnackBar(
          content: Text(t('Blockieren fehlgeschlagen.', 'Blocking failed.'))));
      return false;
    }
  }
}
