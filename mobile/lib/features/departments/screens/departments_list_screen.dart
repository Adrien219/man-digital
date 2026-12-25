import 'package:flutter/material.dart';
import 'package:man_digital/core/layout/breakpoints.dart';
import 'package:man_digital/core/layout/page_panel.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:man_digital/core/access/access_control.dart';
import 'package:man_digital/core/export/report.dart';
import 'package:man_digital/core/widgets/access_denied_view.dart';
import 'package:man_digital/core/widgets/report_menu.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/features/departments/models/department_model.dart';
import 'package:man_digital/features/departments/models/membership_model.dart';
import 'package:man_digital/features/departments/providers/departments_provider.dart';
import 'package:man_digital/features/departments/widgets/department_card.dart';
import 'package:man_digital/features/members/widgets/member_picker.dart';
import 'package:man_digital/l10n/app_localizations.dart';

class DepartmentsListScreen extends ConsumerStatefulWidget {
  const DepartmentsListScreen({super.key});

  @override
  ConsumerState<DepartmentsListScreen> createState() =>
      _DepartmentsListScreenState();
}

class _DepartmentsListScreenState extends ConsumerState<DepartmentsListScreen> {
  bool _showArchived = false;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final role = ref.watch(authProvider).user?.role;
    if (!canConsultDepartments(role)) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.departmentsTitle)),
        body: const AccessDeniedView(),
      );
    }
    final AsyncValue<List<DepartmentModel>> async = ref.watch(
      _showArchived ? archivedDepartmentsProvider : departmentsProvider,
    );
    final String query = _query.trim().toLowerCase();
    final List<DepartmentModel> items = <DepartmentModel>[
      for (final DepartmentModel department
          in async.value ?? const <DepartmentModel>[])
        if (department.name.toLowerCase().contains(query)) department,
    ];
    final bool seesMembers = canViewMemberDirectory(role);
    final List<MembershipModel> memberships =
        ref.watch(membershipsProvider).value ?? const <MembershipModel>[];
    int? memberCount(DepartmentModel department) => seesMembers
        ? memberships
              .where(
                (MembershipModel m) =>
                    m.departmentId == department.id &&
                    ref.watch(memberNameProvider(m.memberId)) != null,
              )
              .length
        : null;
    String? leader(DepartmentModel department) =>
        seesMembers && department.leaderMemberId != null
        ? ref.watch(memberNameProvider(department.leaderMemberId!))
        : null;

    final bool wide = isDesktop(context);
    final Widget archiveToggle = SegmentedButton<bool>(
      segments: <ButtonSegment<bool>>[
        ButtonSegment<bool>(
          value: false,
          label: Text(l10n.departmentShowActive),
        ),
        ButtonSegment<bool>(
          value: true,
          label: Text(l10n.departmentShowArchived),
        ),
      ],
      selected: <bool>{_showArchived},
      onSelectionChanged: (Set<bool> value) =>
          setState(() => _showArchived = value.first),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.departmentsTitle),
        actions: <Widget>[
          ReportMenu(
            report: () => Report(
              title: l10n.departmentsTitle,
              fileName: 'departements',
              subtitle: _showArchived ? l10n.departmentShowArchived : null,
              sections: <ReportSection>[
                ReportSection(
                  columns: <String>[
                    l10n.departmentNameLabel,
                    l10n.departmentDescriptionLabel,
                    if (seesMembers) ...<String>[
                      l10n.departmentLeaderRoleLabel,
                      l10n.adminEntryMembersTitle,
                    ],
                  ],
                  rows: <List<String>>[
                    for (final DepartmentModel department in items)
                      <String>[
                        department.name,
                        department.description ?? '',
                        if (seesMembers) ...<String>[
                          leader(department) ?? '',
                          '${memberCount(department)}',
                        ],
                      ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: canManageDepartments(role) && !wide
          ? FloatingActionButton.extended(
              onPressed: () => context.push('/departments/new'),
              icon: const Icon(Icons.add),
              label: Text(l10n.departmentCreateTitle),
            )
          : null,
      body: PageWithPanel(
        title: l10n.panelFiltersTitle,
        panel: <Widget>[
          Text(
            l10n.panelFilterBy,
            style: Theme.of(context).textTheme.labelLarge,
          ),
          const SizedBox(height: 8),
          archiveToggle,
          const SizedBox(height: 24),
          if (canManageDepartments(role))
            PanelAction(
              icon: Icons.add,
              label: l10n.departmentCreateTitle,
              hint: l10n.panelNewDepartmentHint,
              onTap: () => context.push('/departments/new'),
            ),
        ],
        child: RefreshIndicator(
          onRefresh: () => ref.read(departmentsProvider.notifier).refresh(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            children: <Widget>[
              if (!wide) ...<Widget>[archiveToggle, const SizedBox(height: 12)],
              TextField(
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: l10n.departmentSearchHint,
                ),
                onChanged: (String value) => setState(() => _query = value),
              ),
              const SizedBox(height: 12),
              if (async.hasError)
                Text(l10n.financeGenericError)
              else if (items.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    l10n.departmentEmpty,
                    textAlign: TextAlign.center,
                  ),
                )
              else
                for (final DepartmentModel department in items)
                  DepartmentCard(
                    department: department,
                    leaderName: leader(department),
                    memberCount: memberCount(department),
                    onTap: () => context.push('/departments/${department.id}'),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}
