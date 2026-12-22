import 'package:flutter/material.dart';
import 'app.dart';
import 'core/supabase_config.dart';
import 'core/l10n.dart';
import 'core/theme/app_colors.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseConfig.init();
  await L10n.load();
  await ThemeController.load();
  runApp(const AeternaApp());
}
