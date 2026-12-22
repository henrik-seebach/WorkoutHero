import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/l10n.dart';
import '../../core/support_service.dart';

/// Impressum / Anbieterkennzeichnung nach § 5 DDG.
class ImpressumScreen extends StatelessWidget {
  const ImpressumScreen({super.key});

  // Anbieter – bei Umzug hier und in docs/impressum.html anpassen
  static const name = 'Henrik Seebach';
  static const street = 'Berliner Allee 6b';
  static const city = '64295 Darmstadt';

  @override
  Widget build(BuildContext context) {
    TextStyle h = TextStyle(color: AppColors.text, fontWeight: FontWeight.bold, fontSize: 15);
    TextStyle p = TextStyle(color: AppColors.t70, fontSize: 13.5, height: 1.45);
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(t('Impressum', 'Legal notice')),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
          children: [
            Text(t('Angaben gemäß § 5 DDG', 'Information pursuant to § 5 DDG (German Digital Services Act)'), style: h),
            const SizedBox(height: 8),
            Text('$name\n$street\n$city\n${t('Deutschland', 'Germany')}', style: p),
            const SizedBox(height: 20),
            Text(t('Kontakt', 'Contact'), style: h),
            const SizedBox(height: 8),
            Text(
              '${t('E-Mail', 'Email')}: ${SupportService.supportEmail}\n'
              '${t('Oder direkt in der App unter Einstellungen → Support.', 'Or directly in the app under Settings → Support.')}',
              style: p,
            ),
            const SizedBox(height: 20),
            Text(t('Verbraucherstreitbeilegung', 'Consumer dispute resolution'), style: h),
            const SizedBox(height: 8),
            Text(
              t('Wir sind nicht bereit und nicht verpflichtet, an Streitbeilegungsverfahren vor einer Verbraucherschlichtungsstelle teilzunehmen.',
                  'We are neither willing nor obliged to participate in dispute resolution proceedings before a consumer arbitration board.'),
              style: p,
            ),
          ],
        ),
      ),
    );
  }
}
