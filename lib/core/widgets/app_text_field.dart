import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

import '../l10n.dart';

/// Einheitliches Eingabefeld. Bei [obscure] erscheint rechts ein Auge,
/// mit dem man das Passwort ein- und ausblenden kann.
class AppTextField extends StatefulWidget {
  final TextEditingController controller;
  final String hint;
  final IconData? icon;
  final bool obscure;
  final TextInputType? keyboardType;

  const AppTextField({
    super.key,
    required this.controller,
    required this.hint,
    this.icon,
    this.obscure = false,
    this.keyboardType,
  });

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  bool _visible = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.t12),
      ),
      child: TextField(
        controller: widget.controller,
        obscureText: widget.obscure && !_visible,
        keyboardType: widget.keyboardType,
        style: TextStyle(color: AppColors.text),
        decoration: InputDecoration(
          prefixIcon: widget.icon == null
              ? null
              : Icon(widget.icon, color: AppColors.t38, size: 20),
          suffixIcon: widget.obscure
              ? IconButton(
                  tooltip: _visible
                      ? t('Passwort verbergen', 'Hide password')
                      : t('Passwort anzeigen', 'Show password'),
                  icon: Icon(
                    _visible
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    color: AppColors.t38,
                    size: 20,
                  ),
                  onPressed: () => setState(() => _visible = !_visible),
                )
              : null,
          hintText: widget.hint,
          hintStyle: TextStyle(color: AppColors.t38),
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        ),
      ),
    );
  }
}

/// Hinweis-Box für Bestätigungscodes: Mails landen oft im Spam.
class SpamHint extends StatelessWidget {
  const SpamHint({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.amber.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.amber.withValues(alpha: 0.5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.mark_email_unread_outlined,
              color: Colors.amber, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              t('Keine E-Mail bekommen? Schau unbedingt in deinem Spam-Ordner nach. Die Mail kommt von workoutherosupport@gmail.com. Markiere sie am besten als „Kein Spam“.',
                  'No email? Please check your spam folder. The email comes from workoutherosupport@gmail.com. Marking it as "Not spam" helps.'),
              style: TextStyle(color: AppColors.text, fontSize: 13, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}
