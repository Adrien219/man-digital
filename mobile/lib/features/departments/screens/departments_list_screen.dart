import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:man_digital/core/access/access_control.dart';
import 'package:man_digital/core/widgets/access_denied_view.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/features/departments/providers/departments_provider.dart';
import 'package:man_digital/features/departments/widgets/department_card.dart';
import 'package:man_digital/l10n/app_localizations.dart';

class DepartmentsListScreen extends ConsumerStatefulWidget {
  const DepartmentsListScreen({super.key});

  @override
  ConsumerState<DepartmentsListScreen> createState() => _DepartmentsListScreenState();
}

class _DepartmentsListScreenState extends ConsumerState<DepartmentsListScreen> {
  bool _showArchived = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final user = ref.watch(authProvider).user;
    if (!canConsultDepartments(user?.role)) {
      return Scaffold(appBar: AppBar(title: Text(l10n.departmentsTitle)), body: const AccessDeniedView());
    }
    final activeAsync = ref.watch(departmentsProvider);
    final archivedAsync = ref.watch(archivedDepartmentsProvider);
    final async = _showArchived ? archivedAsync : activeAsync;
    final canManage = canManageDepartments(user?.role);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.departmentsTitle)),
      floatingActionButton: canManage && !_showArchived
          ? FloatingActionButton(
              onPressed: () => context.push('/departments/new'),
              child: const Icon(Icons.add),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FilterChip(
                label: Text(_showArchived ? l10n.departmentShowArchived : l10n.departmentShowActive),
                selected: _showArchived,
                onSelected: (value) => setState(() => _showArchived = value),
              ),
            ),
          ),
          Expanded(
            child: async.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text(l10n.financeGenericError)),
              data: (items) {
                if (items.isEmpty) {
                  return Center(child: Text(l10n.departmentEmpty));
                }
                return RefreshIndicator(
                  onRefresh: () async {
                    await ref.read(departmentsProvider.notifier).refresh();
                    ref.invalidate(archivedDepartmentsProvider);
                  },
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: items.length,
                    itemBuilder: (context, i) {
                      final d = items[i];
                      return DepartmentCard(
                        department: d,
                        onTap: canManage && !_showArchived
                            ? () => context.push('/departments/${d.id}/edit')
                            : null,
                        onArchive: canManage && d.deletedAt == null
                            ? () async {
                                await ref.read(departmentsProvider.notifier).archive(d.id);
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.departmentArchived)));
                                }
                              }
                            : null,
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
