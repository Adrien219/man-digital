import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:man_digital/core/access/access_control.dart';
import 'package:man_digital/core/export/report.dart';
import 'package:man_digital/core/widgets/report_menu.dart';
import 'package:man_digital/features/admin/widgets/family_form_sheet.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/features/members/models/family_model.dart';
import 'package:man_digital/features/members/models/member_model.dart';
import 'package:man_digital/features/members/providers/families_provider.dart';
import 'package:man_digital/features/members/providers/members_provider.dart';
import 'package:man_digital/features/members/widgets/member_picker.dart';
import 'package:man_digital/l10n/app_localizations.dart';

class AdminFamiliesScreen extends ConsumerStatefulWidget {
  const AdminFamiliesScreen({super.key});

  @override
  ConsumerState<AdminFamiliesScreen> createState() =>
      _AdminFamiliesScreenState();
}

class _AdminFamiliesScreenState extends ConsumerState<AdminFamiliesScreen> {
  String _query = '';
  bool _showDeleted = false;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final role = ref.watch(authProvider).user?.role;
    if (!canViewMemberDirectory(role)) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.adminFamiliesTitle)),
        body: Center(child: Text(l10n.roleAccessDenied)),
      );
    }
    final AsyncValue<List<FamilyModel>> async =
        ref.watch(_showDeleted ? deletedFamiliesProvider : familiesProvider);
    final String query = _query.trim().toLowerCase();
    final List<FamilyModel> items = <FamilyModel>[
      for (final FamilyModel family in async.value ?? const <FamilyModel>[])
        if ('${family.name} ${family.address ?? ''}'
            .toLowerCase()
            .contains(query))
          family,
    ];
    final Map<String, int> sizes = <String, int>{};
    for (final MemberModel member
        in ref.watch(allMembersProvider).value ?? const <MemberModel>[]) {
      final String? familyId = member.familyId;
      if (familyId != null) sizes[familyId] = (sizes[familyId] ?? 0) + 1;
    }
    String? head(FamilyModel family) => family.headMemberId == null
        ? null
        : ref.watch(memberNameProvider(family.headMemberId!));

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.adminFamiliesTitle),
        actions: <Widget>[
          ReportMenu(
            report: () => Report(
              title: l10n.adminFamiliesTitle,
              fileName: 'familles',
              subtitle: _showDeleted ? l10n.filterDeleted : null,
              sections: <ReportSection>[
                ReportSection(
                  columns: <String>[
                    l10n.adminFamilyNameLabel,
                    l10n.familyHeadLabel,
                    l10n.adminFamilyAddressLabel,
                    l10n.adminEntryMembersTitle,
                  ],
                  rows: <List<String>>[
                    for (final FamilyModel family in items)
                      <String>[
                        family.name,
                        head(family) ?? '',
                        family.address ?? '',
                        '${sizes[family.id] ?? 0}',
                      ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: canManageMembers(role)
          ? FloatingActionButton.extended(
              onPressed: () => showFamilyForm(context),
              icon: const Icon(Icons.add),
              label: Text(l10n.adminFamilyNewTitle),
            )
          : null,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: <Widget>[
          TextField(
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: l10n.familySearchHint,
            ),
            onChanged: (String value) => setState(() => _query = value),
          ),
          if (canManageMembers(role)) ...<Widget>[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: FilterChip(
                label: Text(l10n.filterDeleted),
                selected: _showDeleted,
                onSelected: (bool on) => setState(() => _showDeleted = on),
              ),
            ),
          ],
          const SizedBox(height: 12),
          if (async.hasError)
            Text(l10n.financeGenericError)
          else if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(l10n.familyEmpty, textAlign: TextAlign.center),
            )
          else
            for (final FamilyModel family in items)
              Card(
                margin: const EdgeInsets.only(bottom: 8),
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  leading: const Icon(Icons.family_restroom_outlined),
                  title: Text(family.name),
                  subtitle: Text(
                    <String>[
                      l10n.supervisionMembersCount(sizes[family.id] ?? 0),
                      family.address ?? l10n.adminFamilyNoAddress,
                    ].join(' • '),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/admin/families/${family.id}'),
                ),
              ),
        ],
      ),
    );
  }
}
