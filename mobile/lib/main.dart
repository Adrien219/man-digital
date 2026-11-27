import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:man_digital/core/router/app_router.dart';
import 'package:man_digital/core/theme/app_theme.dart';
import 'package:man_digital/l10n/app_localizations.dart';

void main() {
  runApp(const ProviderScope(child: ManDigitalApp()));
}

class ManDigitalApp extends ConsumerWidget {
  const ManDigitalApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context)!.appTitle,
      theme: AppTheme.light(),
      routerConfig: ref.watch(appRouterProvider),
      locale: const Locale('fr'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
    );
  }
}
