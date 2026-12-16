import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:man_digital/core/database/app_database.dart';
import 'package:man_digital/core/sync/sync_controller.dart';
import 'package:man_digital/core/utils/uuid.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/features/members/providers/members_provider.dart';
import 'package:man_digital/l10n/app_localizations.dart';

class FamilyItem {
  const FamilyItem({required this.id, required this.name, this.address});
  final String id;
  final String name;
  final String? address;
}

class FamiliesNotifier extends AsyncNotifier<List<FamilyItem>> {
  @override
  Future<List<FamilyItem>> build() async {
    final db = ref.watch(appDatabaseProvider);
    final rows = await db.getActiveFamilies();
    return rows
        .map((r) => FamilyItem(id: r.id, name: r.name, address: r.address))
        .toList();
  }

  Future<void> refresh() async {
    state = const AsyncLoading<List<FamilyItem>>();
    state = await AsyncValue.guard(build);
  }

  Future<void> createFamily({required String name, String? address}) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final db = ref.read(appDatabaseProvider);
    final user = ref.read(authProvider).user;
    await db.upsertFamilyOffline(
      id: newUuid(),
      name: trimmed,
      address: address,
      operation: 'create',
      actorUserId: user?.id,
      actorRole: user?.role.value,
    );

    await refresh();
  }
}

final familiesProvider =
    AsyncNotifierProvider<FamiliesNotifier, List<FamilyItem>>(FamiliesNotifier.new);

class AdminFamiliesScreen extends ConsumerWidget {
  const AdminFamiliesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final user = ref.watch(authProvider).user;
    final familiesAsync = ref.watch(familiesProvider);

    if (user == null || !canViewDirectory(user.role)) {
      return Scaffold(appBar: AppBar(title: Text(l10n.adminFamiliesTitle)), body: Center(child: Text(l10n.roleAccessDenied)));
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.adminFamiliesTitle),
        actions: [
          IconButton(
            tooltip: l10n.adminFamiliesRefresh,
            onPressed: () => ref.read(syncControllerProvider.notifier).sync(),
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
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(l10n.adminFamiliesEmpty, textAlign: TextAlign.center),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final f = items[index];
              final name = f.name;
              final address = (f.address ?? '').trim();
              return Card(
                child: ListTile(
                  leading: const Icon(Icons.family_restroom_outlined),
                  title: Text(name.isEmpty ? l10n.adminFamilyUnnamed : name),
                  subtitle: Text(address.isEmpty ? l10n.adminFamilyNoAddress : address),
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(l10n.adminFamilyLoadError('$e'), textAlign: TextAlign.center),
          ),
        ),
      ),
    );
  }

  Future<void> _showCreateDialog(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final nameCtrl = TextEditingController();
    final addressCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.adminFamilyNewTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, decoration: InputDecoration(labelText: l10n.adminFamilyNameLabel)),
            const SizedBox(height: 12),
            TextField(controller: addressCtrl, decoration: InputDecoration(labelText: l10n.adminFamilyAddressLabel)),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.actionCancel)),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l10n.actionCreate)),
        ],
      ),
    );
    if (ok != true) return;
    final name = nameCtrl.text.trim();
    if (name.isEmpty) return;
    try {
      await ref.read(familiesProvider.notifier).createFamily(
            name: name,
            address: addressCtrl.text.trim().isEmpty ? null : addressCtrl.text.trim(),
          );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.adminFamilySaved)));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.adminFailure('$e'))));
      }
    }
  }
}
