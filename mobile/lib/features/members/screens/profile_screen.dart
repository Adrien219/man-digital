import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/l10n/app_localizations.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final user = ref.watch(authProvider).user;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.profileTitle)),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: user == null
            ? Center(
                child: FilledButton(
                  onPressed: () => context.push('/login'),
                  child: Text(l10n.authLoginButton),
                ),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(user.phoneNumber, style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 8),
                  Text(user.role.value),
                  const Spacer(),
                  OutlinedButton(
                    onPressed: () {
                      ref.read(authProvider.notifier).logout();
                      context.go('/login');
                    },
                    child: Text(l10n.authLogoutButton),
                  ),
                ],
              ),
      ),
    );
  }
}
