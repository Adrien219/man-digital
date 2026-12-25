import 'package:flutter/material.dart';
import 'package:man_digital/core/layout/breakpoints.dart';
import 'package:man_digital/core/layout/page_panel.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:man_digital/core/access/access_control.dart';
import 'package:man_digital/core/export/report.dart';
import 'package:man_digital/core/utils/format.dart';
import 'package:man_digital/core/widgets/report_menu.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/features/members/models/member_model.dart';
import 'package:man_digital/features/members/providers/members_provider.dart';
import 'package:man_digital/features/members/widgets/member_labels.dart';
import 'package:man_digital/l10n/app_localizations.dart';
import 'package:man_digital/core/widgets/skeleton.dart';

class DirectoryScreen extends ConsumerStatefulWidget {
  const DirectoryScreen({super.key, this.initialStatus});

  /// Statut présélectionné (valeur persistée, ex. `converti`).
  final String? initialStatus;

  @override
  ConsumerState<DirectoryScreen> createState() => _DirectoryScreenState();
}

class _DirectoryScreenState extends ConsumerState<DirectoryScreen> {
  late final TextEditingController _search;
  late MemberStatus? _status = widget.initialStatus == null
      ? null
      : MemberStatus.fromValue(widget.initialStatus!);
  bool _showDeleted = false;

  @override
  void initState() {
    super.initState();
    _search = TextEditingController(text: ref.read(memberSearchQueryProvider));
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Report _report(AppLocalizations l10n, List<MemberModel> members) {
    return Report(
      title: l10n.directoryTitle,
      fileName: 'membres',
      subtitle: <String>[
        if (_showDeleted) l10n.filterDeleted,
        if (_status != null) memberStatusLabel(l10n, _status!),
        l10n.supervisionMembersCount(members.length),
      ].join(' · '),
      sections: <ReportSection>[
        ReportSection(
          columns: <String>[
            l10n.memberLastNameLabel,
            l10n.memberFirstNameLabel,
            l10n.memberStatusLabel,
            l10n.phoneLabel,
            l10n.memberEmailLabel,
            l10n.memberBirthDateLabel,
          ],
          rows: <List<String>>[
            for (final MemberModel member in members)
              <String>[
                member.lastName,
                member.firstName,
                memberStatusLabel(l10n, member.status),
                member.phoneNumber ?? '',
                member.email ?? '',
                member.dateOfBirth == null
                    ? ''
                    : formatDate(member.dateOfBirth!),
              ],
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final role = ref.watch(authProvider).user?.role;
    if (!canViewDirectory(role)) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.directoryTitle)),
        body: Center(child: Text(l10n.roleAccessDenied)),
      );
    }
    final bool canManage = canManageMembers(role);
    final AsyncValue<List<MemberModel>> async = ref.watch(
      _showDeleted ? deletedMembersProvider : membersListProvider,
    );
    final List<MemberModel> members = <MemberModel>[
      for (final MemberModel member in async.value ?? const <MemberModel>[])
        if (_status == null || member.status == _status) member,
    ];

    final bool wide = isDesktop(context);
    final Widget filters = Wrap(
      spacing: 8,
      runSpacing: 4,
      children: <Widget>[
        for (final MemberStatus status in MemberStatus.values)
          FilterChip(
            label: Text(memberStatusLabel(l10n, status)),
            selected: _status == status,
            onSelected: (bool on) =>
                setState(() => _status = on ? status : null),
          ),
        if (canManage)
          FilterChip(
            label: Text(l10n.filterDeleted),
            selected: _showDeleted,
            onSelected: (bool on) => setState(() => _showDeleted = on),
          ),
      ],
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.directoryTitle),
        actions: <Widget>[ReportMenu(report: () => _report(l10n, members))],
      ),
      floatingActionButton: canManage && !wide
          ? FloatingActionButton.extended(
              onPressed: () => context.push('/members/new'),
              icon: const Icon(Icons.person_add),
              label: Text(l10n.memberCreateTitle),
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
          filters,
          const SizedBox(height: 24),
          if (canManage) ...<Widget>[
            PanelAction(
              icon: Icons.person_add,
              label: l10n.memberCreateTitle,
              hint: l10n.panelNewMemberHint,
              onTap: () => context.push('/members/new'),
            ),
            PanelAction(
              icon: Icons.family_restroom,
              label: l10n.adminFamiliesTitle,
              hint: l10n.panelFamiliesHint,
              onTap: () => context.push('/admin/families'),
            ),
          ],
        ],
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: TextField(
                controller: _search,
                enabled: !_showDeleted,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: l10n.memberSearchHint,
                ),
                onChanged: (String value) => ref
                    .read(memberSearchQueryProvider.notifier)
                    .setQuery(value),
              ),
            ),
            if (!wide)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Align(alignment: Alignment.centerLeft, child: filters),
              ),
            Expanded(
              child: async.hasError
                  ? Center(child: Text(l10n.financeGenericError))
                  : members.isEmpty
                  ? async.isLoading
                        ? const SkeletonList()
                        : Center(child: Text(l10n.memberEmptyList))
                  : ListView.separated(
                      padding: const EdgeInsets.only(top: 8, bottom: 96),
                      itemCount: members.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (BuildContext context, int index) =>
                          _MemberTile(member: members[index]),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MemberTile extends StatelessWidget {
  const _MemberTile({required this.member});

  final MemberModel member;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    return ListTile(
      leading: CircleAvatar(
        child: Text(
          member.firstName.isEmpty ? '?' : member.firstName[0].toUpperCase(),
        ),
      ),
      title: Text(member.fullName),
      subtitle: Text(
        <String>[
          memberStatusLabel(l10n, member.status),
          ?member.phoneNumber,
        ].join(' • '),
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.push('/members/${member.id}'),
    );
  }
}
