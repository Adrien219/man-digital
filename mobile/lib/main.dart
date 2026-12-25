import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:man_digital/core/layout/desktop_frame.dart';
import 'package:man_digital/core/router/app_router.dart';
import 'package:man_digital/core/sync/sync_controller.dart';
import 'package:man_digital/core/theme/app_theme.dart';
import 'package:man_digital/core/widgets/splash_gate.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/features/notifications/providers/notifications_provider.dart';
import 'package:man_digital/features/notifications/widgets/notification_toast_host.dart';
import 'package:man_digital/l10n/app_localizations.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final ProviderContainer container = ProviderContainer();
  // Session serveur conservée : un rechargement de page ne déconnecte plus.
  // On l'attend avant le premier écran, sinon le routeur juge les droits d'un
  // visiteur et renvoie à l'accueil (actualisation, lien direct). Réseau lent :
  // on n'attend pas plus de quelques secondes.
  await container
      .read(authProvider.notifier)
      .restoreSession()
      .timeout(const Duration(seconds: 6), onTimeout: () => false);
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const ManDigitalApp(),
    ),
  );
}

class ManDigitalApp extends ConsumerWidget {
  const ManDigitalApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Garde la synchronisation active pendant toute la vie de l'application.
    ref.listen(syncControllerProvider, (_, SyncStatus next) {
      ref.read(notificationsProvider.notifier).onSyncChanged(next);
    });
    ref.listen(authProvider, (AuthState? previous, AuthState next) {
      ref.read(notificationsProvider.notifier).onAuthChanged(previous, next);
    });
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context)!.appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(),
      themeMode: ThemeMode.dark,
      routerConfig: ref.watch(appRouterProvider),
      locale: const Locale('fr'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      builder: (BuildContext context, Widget? child) => NotificationToastHost(
        child: SplashGate(
          child: DesktopFrame(child: child ?? const SizedBox.shrink()),
        ),
      ),
    );
  }
}
