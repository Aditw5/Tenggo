import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'core/theme/app_theme.dart';
import 'core/notifications/local_notification_service.dart';
import 'features/auth/presentation/auth_controller.dart';
import 'features/auth/presentation/screens/email_verification_page.dart';
import 'features/auth/presentation/screens/login_page.dart';
import 'features/auth/presentation/screens/splash_screen.dart';
import 'features/dashboard/presentation/main_navigation_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: TenggoApp()));
  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(_initializeServices());
  });
}

Future<void> _initializeServices() async {
  await initializeDateFormatting('id_ID');
  await LocalNotificationService.initialize();
  await MobileAds.instance.initialize();
}

final themeModeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.system);

class TenggoApp extends ConsumerWidget {
  const TenggoApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Tenggo',
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      home: const StartupSplashGate(child: AppGate()),
    );
  }
}

class AppGate extends ConsumerWidget {
  const AppGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);

    if (auth.initializing) {
      return const SplashScreen();
    }

    if (auth.isAuthenticated) {
      if (auth.requiresEmailVerification) {
        return const EmailVerificationPage();
      }
      return const MainNavigationPage();
    }

    return const LoginPage();
  }
}
