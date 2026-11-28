import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'data/locale_store.dart';
import 'l10n/app_localizations.dart';
import 'theme/app_theme.dart';
import 'screens/app_status_screen.dart';
import 'screens/auth/reset_password_screen.dart';
import 'screens/connection_error_screen.dart';
import 'services/app_status_service.dart';
import 'services/connection_monitor.dart';
import 'screens/splash_screen.dart';

final _navigatorKey = GlobalKey<NavigatorState>();

void main() {
  connectionMonitor.start();
  appStatus.start();
  runApp(const AmourApp());
}

class AmourApp extends StatelessWidget {
  const AmourApp({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: appLocale, builder: (_, __) => MaterialApp(
    title: 'Amour', debugShowCheckedModeBanner: false,
    theme: AppTheme.light(), scrollBehavior: const AppScrollBehavior(),
    // null follows the phone's language; unsupported languages fall back to English.
    locale: appLocale.locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    navigatorKey: _navigatorKey,
    // Maintenance / force update, then offline / server-down, over everything.
    builder: (_, child) => AppStatusGate(navigatorKey: _navigatorKey,
        child: ConnectionGate(child: child ?? const SizedBox.shrink())),
    home: _home()));

  /// The reset email links to `<app>/reset-password?token=…`; on web that opens the reset screen.
  static Widget _home() {
    final uri = Uri.base, token = uri.queryParameters['token'];
    if (kIsWeb && token != null && token.isNotEmpty && uri.path.endsWith('/reset-password')) {
      return ResetPasswordScreen(token: token);
    }
    return const SplashScreen();
  }
}
