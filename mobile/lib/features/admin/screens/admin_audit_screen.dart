import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:man_digital/core/network/authed_dio_provider.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/features/members/providers/members_provider.dart';
import 'package:man_digital/l10n/app_localizations.dart';

final auditLogsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final auth = ref.watch(authProvider);
  if (auth.accessToken == null || auth.accessToken == 'offline-token') return const [];
  final dio = ref.read(authedDioProvider);
  final resp = await dio.get<Map<String, dynamic>>('/admin/audit-logs', queryParameters: {'page': 1, 'size': 100});
  final data = resp.data ?? <String, dynamic>{};
  return ((data['items'] as List<dynamic>? ?? [])).map((e) => Map<String, dynamic>.from(e as Map)).toList();
});

class AdminAuditScreen extends ConsumerWidget {
  const AdminAuditScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final user = ref.watch(authProvider).user;
    final logsAsync = ref.watch(auditLogsProvider);
    final isOfflineToken = ref.watch(authProvider).accessToken == 'offline-token' || ref.watch(authProvider).accessToken == null;
    if (user == null || !canViewDirectory(user.role)) {
      return Scaffold(appBar: AppBar(title: Text(l10n.adminAuditTitle)), body: Center(child: Text(l10n.roleAccessDenied)));
    }
    return Scaffold(
      appBar: AppBar(title: Text(l10n.adminAuditTitle), actions: [
        IconButton(onPressed: () => ref.invalidate(auditLogsProvider), icon: const Icon(Icons.refresh)),
      ]),
      body: logsAsync.when(
        data: (items) {
          if (items.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  isOfflineToken ? l10n.adminAuditOfflineEmpty : l10n.adminAuditApiEmpty,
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
              final a = items[i];
              return Card(
                child: ListTile(
                  leading: const Icon(Icons.history),
                  title: Text('${a['action']} · ${a['table_name']}'),
                  subtitle: Text(l10n.adminAuditEntity((a['entity_id'] ?? '-').toString(), (a['created_at'] ?? '').toString())),
                  isThreeLine: true,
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
              l10n.adminAuditUnavailable(e is DioException ? (e.message ?? e.type.name) : '$e'),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}
