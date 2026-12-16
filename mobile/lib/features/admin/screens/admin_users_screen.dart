import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:man_digital/core/network/authed_dio_provider.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/features/members/providers/members_provider.dart';
import 'package:man_digital/l10n/app_localizations.dart';

final adminUsersProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final auth = ref.watch(authProvider);
  if (auth.accessToken == null || auth.accessToken == 'offline-token') return const [];
  final dio = ref.read(authedDioProvider);
  final resp = await dio.get<Map<String, dynamic>>('/admin/users', queryParameters: {'page': 1, 'size': 100});
  final data = resp.data ?? <String, dynamic>{};
  return ((data['items'] as List<dynamic>? ?? [])).map((e) => Map<String, dynamic>.from(e as Map)).toList();
});

class AdminUsersScreen extends ConsumerWidget {
  const AdminUsersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final user = ref.watch(authProvider).user;
    final usersAsync = ref.watch(adminUsersProvider);
    final isOfflineToken = ref.watch(authProvider).accessToken == 'offline-token' || ref.watch(authProvider).accessToken == null;
    if (user == null || !canViewDirectory(user.role)) {
      return Scaffold(appBar: AppBar(title: const Text('Utilisateurs')), body: Center(child: Text(l10n.roleAccessDenied)));
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Utilisateurs & rôles'), actions: [
        IconButton(onPressed: () => ref.invalidate(adminUsersProvider), icon: const Icon(Icons.refresh)),
      ]),
      floatingActionButton: FloatingActionButton(
        onPressed: isOfflineToken
            ? null
            : () => _create(context, ref),
        child: const Icon(Icons.person_add_alt_1),
      ),
      body: usersAsync.when(
        data: (items) {
          if (items.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  isOfflineToken
                      ? "Gestion des utilisateurs/rôles indisponible hors ligne.\nConnectez-vous au backend (bouton « Se connecter ») pour gérer les comptes."
                      : "Aucun utilisateur chargé depuis l'API.",
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, i) {
              final u = items[i];
              final active = u['is_active'] == true;
              return Card(
                child: ListTile(
                  leading: Icon(active ? Icons.verified_user_outlined : Icons.person_off_outlined, color: active ? Colors.teal : Colors.grey),
                  title: Text((u['phone_number'] ?? '').toString()),
                  subtitle: Text('Rôle: ${(u['role'] ?? '').toString()} · ${active ? 'Actif' : 'Inactif'}'),
                  trailing: IconButton(
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () => _edit(context, ref, u),
                  ),
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              "Utilisateurs/rôles indisponibles (hors ligne ou API inaccessible).\nCette gestion nécessite le backend.\n\nDétail: ${e is DioException ? (e.message ?? e.type.name) : e}",
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    final phone = TextEditingController(text: '+243');
    final pass = TextEditingController();
    String role = 'secretary';
    final ok = await showDialog<bool>(context: context, builder: (context) {
      return StatefulBuilder(builder: (context, setS) => AlertDialog(
        title: const Text('Nouvel utilisateur'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: phone, decoration: const InputDecoration(labelText: 'Téléphone (+243...)')),
          const SizedBox(height: 8),
          TextField(controller: pass, decoration: const InputDecoration(labelText: 'Mot de passe (min 8)')),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(value: role, decoration: const InputDecoration(labelText: 'Rôle'),
            items: const [
              DropdownMenuItem(value: 'super_admin', child: Text('super_admin')),
              DropdownMenuItem(value: 'pastor', child: Text('pastor')),
              DropdownMenuItem(value: 'secretary', child: Text('secretary')),
              DropdownMenuItem(value: 'treasurer', child: Text('treasurer')),
              DropdownMenuItem(value: 'member', child: Text('member')),
            ],
            onChanged: (v) => setS(() => role = v ?? role),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Créer')),
        ],
      ));
    });
    if (ok != true) return;
    try {
      final dio = ref.read(authedDioProvider);
      await dio.post('/admin/users', data: {'phone_number': phone.text.trim(), 'password': pass.text, 'role': role, 'is_active': true});
      ref.invalidate(adminUsersProvider);
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Utilisateur créé.')));
    } catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Échec: $e')));
    }
  }

  Future<void> _edit(BuildContext context, WidgetRef ref, Map<String, dynamic> u) async {
    String role = (u['role'] ?? 'member').toString();
    bool active = u['is_active'] == true;
    final ok = await showDialog<bool>(context: context, builder: (context) {
      return StatefulBuilder(builder: (context, setS) => AlertDialog(
        title: Text('Modifier ${(u['phone_number'] ?? '').toString()}'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          DropdownButtonFormField<String>(value: role, decoration: const InputDecoration(labelText: 'Rôle'),
            items: const [
              DropdownMenuItem(value: 'super_admin', child: Text('super_admin')),
              DropdownMenuItem(value: 'pastor', child: Text('pastor')),
              DropdownMenuItem(value: 'secretary', child: Text('secretary')),
              DropdownMenuItem(value: 'treasurer', child: Text('treasurer')),
              DropdownMenuItem(value: 'member', child: Text('member')),
            ],
            onChanged: (v) => setS(() => role = v ?? role),
          ),
          const SizedBox(height: 8),
          SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Actif'), value: active, onChanged: (v) => setS(() => active = v)),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Enregistrer')),
        ],
      ));
    });
    if (ok != true) return;
    try {
      final dio = ref.read(authedDioProvider);
      await dio.patch('/admin/users/${u['id']}', data: {'role': role, 'is_active': active});
      ref.invalidate(adminUsersProvider);
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Utilisateur mis à jour.')));
    } catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Échec: $e')));
    }
  }
}
