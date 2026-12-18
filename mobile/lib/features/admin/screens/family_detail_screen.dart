import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:man_digital/core/access/access_control.dart';
import 'package:man_digital/core/export/report.dart';
import 'package:man_digital/core/widgets/contact_bar.dart';
import 'package:man_digital/core/widgets/feedback.dart';
import 'package:man_digital/core/widgets/form_fields.dart';
import 'package:man_digital/core/widgets/report_menu.dart';
import 'package:man_digital/features/admin/widgets/family_form_sheet.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/features/members/models/family_model.dart';
import 'package:man_digital/features/members/models/member_model.dart';
import 'package:man_digital/features/members/providers/families_provider.dart';
import 'package:man_digital/features/members/providers/members_provider.dart';
import 'package:man_digital/features/members/widgets/member_labels.dart';
import 'package:man_digital/features/members/widgets/member_picker.dart';
import 'package:man_digital/l10n/app_localizations.dart';
import 'package:man_digital/core/widgets/skeleton.dart';

class FamilyDetailScreen extends ConsumerWidget {
  const FamilyDetailScreen({super.key, required this.familyId});

  final String familyId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final AsyncValue<List<FamilyModel>> active = ref.watch(familiesProvider);
    final AsyncValue<List<FamilyModel>> deleted =
        ref.watch(deletedFamiliesProvider);
    final FamilyModel? family = <FamilyModel>[
      ...active.value ?? const <FamilyModel>[],
      ...deleted.value ?? const <FamilyModel>[],
    ].where((FamilyModel f) => f.id == familyId).firstOrNull;
    if (family == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.auditEntityFamily)),
        body: Center(
          child: active.isLoading || deleted.isLoading
              ? const GoldLoader()
              : Text(l10n.recordNotFound),
        ),
      );
    }

    final bool canManage =
        canManageMembers(ref.watch(authProvider).user?.role);
    final bool editable = canManage && !family.isDeleted;
    final List<MemberModel> all =
        ref.watch(allMembersProvider).value ?? const <MemberModel>[];
    final List<MemberModel> members = all
        .where((MemberModel m) => m.familyId == familyId)
        .toList(growable: false);
    final MemberModel? head =
        all.where((MemberModel m) => m.id == family.headMemberId).firstOrNull;
    final MemberRepository repository = ref.read(memberRepositoryProvider);
    final FamiliesNotifier notifier = ref.read(familiesProvider.notifier);

    Future<void> addMember() async {
      final MemberModel? member = await pickMember(
        context,
        exclude: <String>{for (final MemberModel m in members) m.id},
      );
      if (member == null) return;
      await repository.saveMember(
        member: member.copyWith(familyId: familyId),
        isCreate: false,
      );
    }

    Future<void> delete() async {
      if (!await confirmDelete(context, family.name)) return;
      await notifier.delete(familyId);
      if (context.mounted) showMessage(context, l10n.deletedNotice);
    }

    Future<void> restore() async {
      await notifier.restore(familyId);
      if (context.mounted) showMessage(context, l10n.restoredNotice);
    }

    Report report() => Report(
          title: l10n.familyReportTitle(family.name),
          fileName: 'famille_${family.id.split('-').first}',
          subtitle: family.isDeleted ? l10n.deletedNotice : null,
          sections: <ReportSection>[
            ReportSection(
              fields: <(String, String)>[
                (
                  l10n.familyHeadLabel,
                  head?.fullName ?? l10n.notProvided,
                ),
                (
                  l10n.adminFamilyAddressLabel,
                  family.address ?? l10n.notProvided,
                ),
              ],
            ),
            if (members.isNotEmpty)
              ReportSection(
                title: l10n.adminEntryMembersTitle,
                columns: <String>[
                  l10n.memberLastNameLabel,
                  l10n.memberFirstNameLabel,
                  l10n.memberStatusLabel,
                  l10n.phoneLabel,
                ],
                rows: <List<String>>[
                  for (final MemberModel member in members)
                    <String>[
                      member.lastName,
                      member.firstName,
                      memberStatusLabel(l10n, member.status),
                      member.phoneNumber ?? '',
                    ],
                ],
              ),
          ],
        );

    return Scaffold(
      appBar: AppBar(
        title: Text(family.name),
        actions: <Widget>[
          if (editable)
            IconButton(
              tooltip: l10n.actionEdit,
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => showFamilyForm(context, family: family),
            ),
          ReportMenu(report: report),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          if (family.isDeleted) Text(l10n.deletedNotice),
          InfoRow(label: l10n.adminFamilyAddressLabel, value: family.address),
          InfoRow(
            label: l10n.familyHeadLabel,
            value: head?.fullName,
            onTap: head == null
                ? null
                : () => context.push('/members/${head.id}'),
          ),
          if (head != null)
            ContactBar(phone: head.phoneNumber, email: head.email),
          const Divider(height: 32),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  l10n.supervisionMembersCount(members.length),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              if (editable)
                TextButton.icon(
                  onPressed: addMember,
                  icon: const Icon(Icons.person_add_alt_1_outlined),
                  label: Text(l10n.memberAddButton),
                ),
            ],
          ),
          for (final MemberModel member in members)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.person_outline),
              title: Text(member.fullName),
              subtitle: Text(member.phoneNumber ?? l10n.notProvided),
              onTap: () => context.push('/members/${member.id}'),
              trailing: editable
                  ? IconButton(
                      tooltip: l10n.actionRemove,
                      icon: const Icon(Icons.person_remove_outlined),
                      onPressed: () => repository.saveMember(
                        member: member.copyWith(clearFamilyId: true),
                        isCreate: false,
                      ),
                    )
                  : null,
            ),
          if (canManage) ...<Widget>[
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: family.isDeleted ? restore : delete,
              icon: Icon(
                family.isDeleted ? Icons.restore : Icons.delete_outline,
              ),
              label: Text(
                family.isDeleted ? l10n.actionRestore : l10n.actionDelete,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
