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
import 'package:man_digital/features/members/models/family_model.dart';
import 'package:man_digital/features/members/models/member_model.dart';
import 'package:man_digital/features/members/providers/families_provider.dart';
import 'package:man_digital/features/members/providers/members_provider.dart';
import 'package:man_digital/features/members/widgets/member_labels.dart';
import 'package:man_digital/l10n/app_localizations.dart';
import 'package:man_digital/core/widgets/skeleton.dart';

class MemberDetailScreen extends ConsumerWidget {
  const MemberDetailScreen({super.key, required this.memberId});

  final String memberId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final user = ref.watch(authProvider).user;
    final bool seesDirectory = canViewDirectory(user?.role);
    if (!seesDirectory && (user == null || user.memberId != memberId)) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.memberDetailTitle)),
        body: Center(child: Text(l10n.roleAccessDenied)),
      );
    }
    final AsyncValue<MemberModel?> async =
        ref.watch(memberByIdProvider(memberId));
    final MemberModel? member = async.value;
    if (member == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.memberDetailTitle)),
        body: Center(
          child: async.isLoading
              ? const GoldLoader()
              : Text(l10n.memberNotFound),
        ),
      );
    }

    final bool canManage = canManageMembers(user?.role);
    final FamilyModel? family =
        (ref.watch(familiesProvider).value ?? const <FamilyModel>[])
            .where((FamilyModel f) => f.id == member.familyId)
            .firstOrNull;
    final Set<String> departmentIds = <String>{
      for (final MembershipModel membership
          in ref.watch(membershipsProvider).value ?? const <MembershipModel>[])
        if (membership.memberId == memberId) membership.departmentId,
    };
    final List<DepartmentModel> departments =
        (ref.watch(departmentsProvider).value ?? const <DepartmentModel>[])
            .where((DepartmentModel d) =>
                departmentIds.contains(d.id) || d.leaderMemberId == memberId)
            .toList(growable: false);
    String departmentText(DepartmentModel department) =>
        department.leaderMemberId == memberId
            ? l10n.departmentAsLeader(department.name)
            : department.name;

    String? date(DateTime? value) => value == null ? null : formatDate(value);
    final List<(String, String?)> fields = <(String, String?)>[
      (l10n.memberStatusLabel, memberStatusLabel(l10n, member.status)),
      (l10n.phoneLabel, member.phoneNumber),
      (l10n.memberEmailLabel, member.email),
      (l10n.memberBirthDateLabel, date(member.dateOfBirth)),
      (l10n.memberMarriageDateLabel, date(member.marriageDate)),
    ];

    Future<void> delete() async {
      if (!await confirmDelete(context, member.fullName)) return;
      await ref.read(memberRepositoryProvider).delete(memberId);
      if (context.mounted) showMessage(context, l10n.deletedNotice);
    }

    Future<void> restore() async {
      await ref.read(memberRepositoryProvider).restore(memberId);
      if (context.mounted) showMessage(context, l10n.restoredNotice);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.memberDetailTitle),
        actions: <Widget>[
          if (canEditMember(user, memberId) && !member.isDeleted)
            IconButton(
              tooltip: l10n.actionEdit,
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => context.push('/members/$memberId/edit'),
            ),
          ReportMenu(
            report: () => Report(
              title: member.fullName,
              fileName: 'membre_${member.id.split('-').first}',
              subtitle: l10n.memberDetailTitle,
              sections: <ReportSection>[
                ReportSection(
                  fields: <(String, String)>[
                    for (final (String label, String? value) in fields)
                      (label, value ?? l10n.notProvided),
                    (l10n.auditEntityFamily, family?.name ?? l10n.notProvided),
                    if (departments.isNotEmpty)
                      (
                        l10n.departmentsTitle,
                        departments.map(departmentText).join(', '),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: <Widget>[
          Text(
            member.fullName,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          if (member.isDeleted) Text(l10n.deletedNotice),
          const SizedBox(height: 12),
          ContactBar(phone: member.phoneNumber, email: member.email),
          const SizedBox(height: 12),
          for (final (String label, String? value) in fields)
            InfoRow(label: label, value: value),
          InfoRow(
            label: l10n.auditEntityFamily,
            value: family?.name,
            onTap: family == null || !seesDirectory
                ? null
                : () => context.push('/admin/families/${family.id}'),
          ),
          for (final DepartmentModel department in departments)
            InfoRow(
              label: l10n.auditEntityDepartment,
              value: departmentText(department),
              onTap: () => context.push('/departments/${department.id}'),
            ),
          if (canManage) ...<Widget>[
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: member.isDeleted ? restore : delete,
              icon: Icon(
                member.isDeleted ? Icons.restore : Icons.delete_outline,
              ),
              label: Text(
                member.isDeleted ? l10n.actionRestore : l10n.actionDelete,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
