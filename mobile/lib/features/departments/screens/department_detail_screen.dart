import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:man_digital/core/access/access_control.dart';
import 'package:man_digital/core/export/report.dart';
import 'package:man_digital/core/utils/format.dart';
import 'package:man_digital/core/widgets/contact_bar.dart';
import 'package:man_digital/core/widgets/feedback.dart';
import 'package:man_digital/core/widgets/form_fields.dart';
import 'package:man_digital/core/widgets/report_menu.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/features/departments/models/department_model.dart';
import 'package:man_digital/features/departments/models/membership_model.dart';
import 'package:man_digital/features/departments/providers/departments_provider.dart';
import 'package:man_digital/features/members/models/member_model.dart';
import 'package:man_digital/features/members/providers/members_provider.dart';
import 'package:man_digital/features/members/widgets/member_picker.dart';
import 'package:man_digital/l10n/app_localizations.dart';
import 'package:man_digital/core/widgets/skeleton.dart';

class DepartmentDetailScreen extends ConsumerWidget {
  const DepartmentDetailScreen({super.key, required this.departmentId});

  final String departmentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final AsyncValue<DepartmentModel?> async =
        ref.watch(departmentByIdProvider(departmentId));
    final DepartmentModel? department = async.value;
    if (department == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.auditEntityDepartment)),
        body: Center(
          child: async.isLoading
              ? const GoldLoader()
              : Text(l10n.recordNotFound),
        ),
      );
    }

    final role = ref.watch(authProvider).user?.role;
    final bool canManage = canManageDepartments(role);
    final bool seesMembers = canViewMemberDirectory(role);
    final TextTheme textTheme = Theme.of(context).textTheme;
    final DepartmentsNotifier notifier = ref.read(departmentsProvider.notifier);

    final Map<String, MemberModel> membersById = <String, MemberModel>{
      for (final MemberModel member
          in ref.watch(allMembersProvider).value ?? const <MemberModel>[])
        member.id: member,
    };
    final MemberModel? leader =
        seesMembers ? membersById[department.leaderMemberId] : null;
    final List<(MembershipModel, MemberModel)> members =
        <(MembershipModel, MemberModel)>[
      for (final MembershipModel membership
          in ref.watch(membershipsProvider).value ?? const <MembershipModel>[])
        if (membership.departmentId == departmentId &&
            membersById[membership.memberId] != null)
          (membership, membersById[membership.memberId]!),
    ]..sort(
            ((MembershipModel, MemberModel) a,
                    (MembershipModel, MemberModel) b) =>
                a.$2.fullName.toLowerCase().compareTo(b.$2.fullName.toLowerCase()),
          );

    final bool hasLeader =
        (department.leaderMemberId ?? department.leaderUserId) != null;
    final String status = department.isDeleted
        ? l10n.departmentArchivedLabel
        : department.isActive
            ? l10n.departmentActiveLabel
            : l10n.departmentInactiveLabel;
    final String leaderText = !hasLeader
        ? l10n.supervisionKpiDepartmentsNoLeader
        : leader?.fullName ?? l10n.departmentLeaderAssigned;

    Report report() => Report(
          title: department.name,
          fileName: 'departement_${department.id.split('-').first}',
          sections: <ReportSection>[
            ReportSection(
              fields: <(String, String)>[
                (
                  l10n.departmentDescriptionLabel,
                  department.description ?? l10n.notProvided,
                ),
                (l10n.memberStatusLabel, status),
                (l10n.departmentLeaderRoleLabel, leaderText),
                if (leader?.phoneNumber != null)
                  (l10n.phoneLabel, leader!.phoneNumber!),
                (l10n.createdAtLabel, formatDate(department.createdAt)),
              ],
            ),
            if (seesMembers && members.isNotEmpty)
              ReportSection(
                title: l10n.adminEntryMembersTitle,
                columns: <String>[
                  l10n.memberLastNameLabel,
                  l10n.memberFirstNameLabel,
                  l10n.phoneLabel,
                ],
                rows: <List<String>>[
                  for (final (_, MemberModel member) in members)
                    <String>[
                      member.lastName,
                      member.firstName,
                      member.phoneNumber ?? '',
                    ],
                ],
              ),
          ],
        );

    Future<void> addMember() async {
      final MemberModel? member = await pickMember(
        context,
        exclude: <String>{
          for (final (_, MemberModel member) in members) member.id,
        },
      );
      if (member == null) return;
      await notifier.addMember(departmentId, member.id);
      if (context.mounted) {
        showMessage(context, l10n.departmentMemberAdded(member.fullName));
      }
    }

    Future<void> removeMember(
      MembershipModel membership,
      MemberModel member,
    ) async {
      final bool confirmed = await confirmAction(
        context,
        title: l10n.departmentMemberRemoveTitle(member.fullName),
        message: l10n.departmentMemberRemoveMessage,
        confirmLabel: l10n.actionRemove,
      );
      if (confirmed) await notifier.removeMember(membership.id);
    }

    Future<void> archive() async {
      final bool confirmed = await confirmAction(
        context,
        title: l10n.departmentArchiveTitle(department.name),
        message: l10n.departmentArchiveMessage,
        confirmLabel: l10n.departmentArchiveButton,
      );
      if (!confirmed) return;
      await notifier.archive(departmentId);
      if (context.mounted) showMessage(context, l10n.departmentArchived);
    }

    Future<void> restore() async {
      String message = l10n.restoredNotice;
      try {
        await notifier.restore(departmentId);
      } on StateError {
        message = l10n.departmentNameDuplicate;
      }
      if (context.mounted) showMessage(context, message);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(department.name),
        actions: <Widget>[
          if (canManage && !department.isDeleted)
            IconButton(
              tooltip: l10n.actionEdit,
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => context.push('/departments/$departmentId/edit'),
            ),
          ReportMenu(report: report),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          InfoRow(
            label: l10n.departmentDescriptionLabel,
            value: department.description,
          ),
          InfoRow(label: l10n.memberStatusLabel, value: status),
          InfoRow(
            label: l10n.departmentLeaderRoleLabel,
            value: leaderText,
            onTap: leader == null
                ? null
                : () => context.push('/members/${leader.id}'),
          ),
          if (leader != null)
            ContactBar(phone: leader.phoneNumber, email: leader.email),
          InfoRow(
            label: l10n.createdAtLabel,
            value: formatDate(department.createdAt),
          ),
          if (seesMembers) ...<Widget>[
            const Divider(height: 32),
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    l10n.supervisionMembersCount(members.length),
                    style: textTheme.titleMedium,
                  ),
                ),
                if (canManage && !department.isDeleted)
                  TextButton.icon(
                    onPressed: addMember,
                    icon: const Icon(Icons.person_add_alt_1_outlined),
                    label: Text(l10n.memberAddButton),
                  ),
              ],
            ),
            for (final (MembershipModel membership, MemberModel member)
                in members)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.person_outline),
                title: Text(member.fullName),
                subtitle: Text(member.phoneNumber ?? l10n.notProvided),
                onTap: () => context.push('/members/${member.id}'),
                trailing: canManage && !department.isDeleted
                    ? IconButton(
                        tooltip: l10n.actionRemove,
                        icon: const Icon(Icons.person_remove_outlined),
                        onPressed: () => removeMember(membership, member),
                      )
                    : null,
              ),
          ],
          if (canManage) ...<Widget>[
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: department.isDeleted ? restore : archive,
              icon: Icon(
                department.isDeleted ? Icons.restore : Icons.archive_outlined,
              ),
              label: Text(
                department.isDeleted
                    ? l10n.actionRestore
                    : l10n.departmentArchiveButton,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
