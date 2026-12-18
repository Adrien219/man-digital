import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:man_digital/core/router/app_router.dart';
import 'package:man_digital/core/sync/sync_controller.dart';
import 'package:man_digital/core/theme/app_theme.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/l10n/app_localizations.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final ProviderContainer container = ProviderContainer();
  // Session serveur conservée : un rechargement de page ne déconnecte plus.
  container.read(authProvider.notifier).restoreSession();
  runApp(UncontrolledProviderScope(container: container, child: const ManDigitalApp()));
}

class ManDigitalApp extends ConsumerWidget {
  const ManDigitalApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Garde la synchronisation active pendant toute la vie de l'application.
    ref.listen(syncControllerProvider, (_, _) {});
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context)!.appTitle,
      theme: AppTheme.dark(),
      themeMode: ThemeMode.dark,
      routerConfig: ref.watch(appRouterProvider),
      locale: const Locale('fr'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
    );
  }
}
