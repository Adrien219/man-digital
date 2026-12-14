import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:man_digital/core/network/authed_dio_provider.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/features/members/providers/members_provider.dart';
import 'package:man_digital/l10n/app_localizations.dart';

final familiesProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final auth = ref.watch(authProvider);
  if (auth.accessToken == null || auth.accessToken == 'offline-token') {
    return const [];
  }
  final dio = ref.read(authedDioProvider);
  final resp = await dio.get<Map<String, dynamic>>('/families', queryParameters: {'page': 1, 'size': 100});
  final data = resp.data ?? <String, dynamic>{};
  final items = (data['items'] as List<dynamic>? ?? <dynamic>[]);
  return items.map((e) => Map<String, dynamic>.from(e as Map)).toList();
});

class AdminFamiliesScreen extends ConsumerWidget {
  const AdminFamiliesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final user = ref.watch(authProvider).user;
    final familiesAsync = ref.watch(familiesProvider);

    if (user == null || !canViewDirectory(user.role)) {
      return Scaffold(appBar: AppBar(title: const Text('Familles')), body: Center(child: Text(l10n.roleAccessDenied)));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Familles'),
        actions: [
          IconButton(
            tooltip: 'Actualiser',
            onPressed: () => ref.invalidate(familiesProvider),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showCreateDialog(context, ref),
        child: const Icon(Icons.add),
      ),
      body: familiesAsync.when(
        data: (items) {
          if (items.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('Aucune famille à afficher.\nConnectez-vous à l\'API (pas hors ligne) puis ajoutez une famille.'),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final f = items[index];
              final name = (f['name'] ?? '').toString();
              final address = (f['address'] ?? '').toString();
              return Card(
                child: ListTile(
                  leading: const Icon(Icons.family_restroom_outlined),
                  title: Text(name.isEmpty ? '(Sans nom)' : name),
                  subtitle: Text(address.isEmpty ? 'Adresse non renseignée' : address),
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('Impossible de charger les familles.\n${e is DioException ? (e.response?.data ?? e.message) : e}'),
          ),
        ),
      ),
    );
  }

  Future<void> _showCreateDialog(BuildContext context, WidgetRef ref) async {
    final nameCtrl = TextEditingController();
    final addressCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Nouvelle famille'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Nom de la famille')),
            const SizedBox(height: 12),
            TextField(controller: addressCtrl, decoration: const InputDecoration(labelText: 'Adresse')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Créer')),
        ],
      ),
    );
    if (ok != true) return;
    final name = nameCtrl.text.trim();
    if (name.isEmpty) return;
    try {
      final dio = ref.read(authedDioProvider);
      await dio.post('/families', data: {'name': name, 'address': addressCtrl.text.trim().isEmpty ? null : addressCtrl.text.trim()});
      ref.invalidate(familiesProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Famille créée.')));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Échec: $e')));
      }
    }
  }
}
