import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:man_digital/core/access/access_control.dart';
import 'package:man_digital/core/database/app_database.dart';
import 'package:man_digital/core/widgets/access_denied_view.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/l10n/app_localizations.dart';
import 'package:man_digital/core/widgets/skeleton.dart';

final auditLogsProvider = FutureProvider.autoDispose((ref) async {
  final db = ref.watch(appDatabaseProvider);
  return db.getAuditLogs(limit: 200);
});

class AuditLogScreen extends ConsumerWidget {
  const AuditLogScreen({super.key});

  String _actionLabel(AppLocalizations l10n, String action) {
    switch (action) {
      case 'create':
        return l10n.auditActionCreate;
      case 'update':
        return l10n.auditActionUpdate;
      case 'soft_delete':
        return l10n.auditActionSoftDelete;
      default:
        return action;
    }
  }

  String _entityLabel(AppLocalizations l10n, String type) {
    switch (type) {
      case 'member':
        return l10n.auditEntityMember;
      case 'donation':
        return l10n.auditEntityDonation;
      case 'transaction':
        return l10n.auditEntityTransaction;
      case 'department':
        return l10n.auditEntityDepartment;
      case 'family':
        return l10n.auditEntityFamily;
      default:
        return type;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final user = ref.watch(authProvider).user;
    final canAll = canViewAuditLog(user?.role);
    final canFinancial = canViewFinancialAuditOnly(user?.role);
    if (!canAll && !canFinancial) {
      return Scaffold(appBar: AppBar(title: Text(l10n.auditTitle)), body: const AccessDeniedView());
    }
    final async = ref.watch(auditLogsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.auditTitle)),
      body: async.when(
        loading: () => const SkeletonList(),
        error: (e, _) => Center(child: Text(l10n.financeGenericError)),
        data: (rows) {
          final filtered = canAll
              ? rows
              : rows.where((r) => r.entityType == 'donation' || r.entityType == 'transaction').toList();
          if (filtered.isEmpty) return Center(child: Text(l10n.auditEmpty));
          return ListView.separated(
            itemCount: filtered.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final r = filtered[i];
              final when = DateFormat('dd/MM/yyyy HH:mm').format(r.occurredAt.toLocal());
              return ListTile(
                leading: const Icon(Icons.history),
                title: Text('${_entityLabel(l10n, r.entityType)} • ${_actionLabel(l10n, r.action)}'),
                subtitle: Text('${l10n.auditActorRole}: ${r.actorRole ?? '-'}\n$when'),
                isThreeLine: true,
              );
            },
          );
        },
      ),
    );
  }
}
