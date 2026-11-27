import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:man_digital/l10n/app_localizations.dart';

class HomeScreen extends StatelessWidget {
const HomeScreen({super.key});

@override
Widget build(BuildContext context) {
final l10n = AppLocalizations.of(context)!;
final textTheme = Theme.of(context).textTheme;

return Scaffold(
  appBar: AppBar(
    title: Text(l10n.appTitle),
    actions: [
      IconButton(
        icon: const Icon(Icons.person_outline),
        onPressed: () => context.push('/profile'),
      ),
    ],
  ),
  body: Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(l10n.homeWelcome, style: textTheme.headlineSmall, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          Text(l10n.homeMotto, style: textTheme.titleMedium, textAlign: TextAlign.center),
          const SizedBox(height: 32),
          FilledButton.icon(
            onPressed: () => context.push('/members'),
            icon: const Icon(Icons.people_outline),
            label: Text(l10n.directoryTitle),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => context.push('/login'),
            icon: const Icon(Icons.login),
            label: Text(l10n.authLoginTitle),
          ),
        ],
      ),
    ),
  ),
);
}
}
