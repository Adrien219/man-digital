import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:man_digital/core/database/app_database.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/features/members/providers/members_provider.dart';
import 'package:man_digital/l10n/app_localizations.dart';

/// Compteurs locaux (Drift) pour la vue d'ensemble admin — source locale, offline-first.
final adminLocalStatsProvider = FutureProvider.autoDispose<({int total, int baptises, int convertis, int visiteurs, int pendingSync})>((ref) async {
  final db = ref.watch(appDatabaseProvider);
  final rows = await db.getActiveMembers();
  int baptises = 0;
  int convertis = 0;
  int visiteurs = 0;
  for (final m in rows) {
    switch (m.status) {
      case 'membre_baptise':
        baptises++;
        break;
      case 'converti':
        convertis++;
        break;
      case 'visiteur':
        visiteurs++;
        break;
    }
  }
  final pending = await db.pendingSyncCount();
  return (total: rows.length, baptises: baptises, convertis: convertis, visiteurs: visiteurs, pendingSync: pending);
});

class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final user = ref.watch(authProvider).user;
    final statsAsync = ref.watch(adminLocalStatsProvider);
    final scheme = Theme.of(context).colorScheme;

    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Administration')),
        body: Center(
          child: FilledButton(
            onPressed: () => context.go('/login'),
            child: Text(l10n.authLoginButton),
          ),
        ),
      );
    }

    final canAdmin = canViewDirectory(user.role);
    if (!canAdmin) {
      return Scaffold(
        appBar: AppBar(title: const Text('Administration')),
        body: Center(child: Text(l10n.roleAccessDenied)),
      );
    }

    final stats = statsAsync.asData?.value;
    final total = stats?.total ?? 0;
    final baptises = stats?.baptises ?? 0;
    final convertis = stats?.convertis ?? 0;
    final visiteurs = stats?.visiteurs ?? 0;
    final pending = stats?.pendingSync ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Administration'),
        actions: [
          IconButton(
            tooltip: l10n.profileTitle,
            onPressed: () => context.push('/profile'),
            icon: const Icon(Icons.account_circle_outlined),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(adminLocalStatsProvider);
          ref.invalidate(pendingSyncCountProvider);
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _HeaderCard(name: user.phoneNumber, role: user.role.value),
            const SizedBox(height: 16),
            Text("Vue d'ensemble", style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 10),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _StatCard(label: 'Membres (total)', value: '$total', icon: Icons.groups_outlined, color: scheme.primary),
                _StatCard(label: 'Baptisés', value: '$baptises', icon: Icons.verified_outlined, color: Colors.teal),
                _StatCard(label: 'Convertis', value: '$convertis', icon: Icons.volunteer_activism_outlined, color: Colors.orange),
                _StatCard(label: 'Visiteurs', value: '$visiteurs', icon: Icons.person_outline, color: Colors.indigo),
              ],
            ),
            const SizedBox(height: 20),
            Text('Gestion administrative', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 10),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.account_balance_wallet_outlined),
                    title: const Text('Comptabilité / trésorerie'),
                    subtitle: const Text('Entrées/sorties USD et CDF, dons, soldes'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/finance/treasury'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.apartment_outlined),
                    title: const Text('Départements'),
                    subtitle: const Text('Création, modification, archivage (sans données nominatives)'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/departments'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.insights_outlined),
                    title: const Text('Supervision globale (Pasteur / Admin)'),
                    subtitle: const Text("Indicateurs globaux de l'église, sans données personnelles"),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/supervision'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.people_alt_outlined),
                    title: const Text('Membres'),
                    subtitle: const Text('Consulter, rechercher, modifier les fiches'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/members'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.person_add_alt_1_outlined),
                    title: const Text('Nouveau membre'),
                    subtitle: const Text('Créer une fiche membre'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/members/new'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.family_restroom_outlined),
                    title: const Text('Familles'),
                    subtitle: const Text('Créer et consulter les foyers (local, hors ligne)'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/admin/families'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.manage_accounts_outlined),
                    title: const Text('Utilisateurs & rôles'),
                    subtitle: const Text('Gestion des comptes (nécessite API backend)'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/admin/users'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.history_outlined),
                    title: const Text("Journal d'audit (local)"),
                    subtitle: const Text('Actions enregistrées sur cet appareil (hors ligne)'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/audit'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.cloud_sync_outlined),
                    title: const Text("Journal d'audit (serveur)"),
                    subtitle: const Text('Nécessite la connexion API backend'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/admin/audit'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: ListTile(
                leading: Icon(Icons.sync_outlined, color: pending > 0 ? Colors.orange : Colors.green),
                title: const Text('Synchronisation locale'),
                subtitle: Text(pending > 0
                    ? '$pending élément(s) en attente de synchronisation'
                    : 'Aucune donnée en attente'),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  "Cette console admin couvre la comptabilité, les départements, la supervision globale, "
                  "les membres, familles, utilisateurs/rôles et l'audit. "
                  "Les compteurs et écritures utilisent la base locale (hors ligne) et se synchronisent quand l'API est disponible.",
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({required this.name, required this.role});
  final String name;
  final String role;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: scheme.primary,
            foregroundColor: scheme.onPrimary,
            child: const Icon(Icons.admin_panel_settings_outlined),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Espace administrateur', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                Text('$name · $role', style: Theme.of(context).textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value, required this.icon, required this.color});
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 170,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color),
              const SizedBox(height: 10),
              Text(value, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(label, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}
