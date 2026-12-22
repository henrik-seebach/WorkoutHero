import 'package:flutter/material.dart';
import 'theme/app_colors.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_config.dart';
import 'user_prefs_service.dart';
import '../features/auth/presentation/screens/login_screen.dart';
import '../features/onboarding/presentation/screens/onboarding_screen.dart';
import '../app_shell.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late final Stream<AuthState> _authStateStream;

  @override
  void initState() {
    super.initState();
    _authStateStream = SupabaseConfig.client.auth.onAuthStateChange;
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: _authStateStream,
      builder: (context, snapshot) {
        final session = SupabaseConfig.client.auth.currentSession;
        if (session == null) return const LoginScreen();

        return FutureBuilder<bool>(
          future: UserPrefsService.isOnboarded(),
          builder: (context, onboardedSnapshot) {
            if (!onboardedSnapshot.hasData) {
              return Scaffold(
                backgroundColor: AppColors.bg,
                body: Center(child: CircularProgressIndicator()),
              );
            }
            return onboardedSnapshot.data!
                ? const AppShell()
                : const OnboardingScreen();
          },
        );
      },
    );
  }
}