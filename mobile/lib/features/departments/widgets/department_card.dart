import 'package:flutter/material.dart';
import 'package:man_digital/features/departments/models/department_model.dart';
import 'package:man_digital/l10n/app_localizations.dart';

class DepartmentCard extends StatelessWidget {
  const DepartmentCard({
    super.key,
    required this.department,
    required this.onTap,
    this.leaderName,
    this.memberCount,
  });

  final DepartmentModel department;
  final VoidCallback onTap;

  /// `null` si le rôle ne donne pas accès à l'annuaire.
  final String? leaderName;
  final int? memberCount;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final bool hasLeader =
        (department.leaderUserId ?? department.leaderMemberId) != null;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: onTap,
        leading: const Icon(Icons.apartment_outlined),
        title: Text(department.name),
        subtitle: Text(
          <String>[
            if (!hasLeader)
              l10n.supervisionKpiDepartmentsNoLeader
            else
              leaderName ?? l10n.departmentLeaderAssigned,
            if (memberCount != null) l10n.supervisionMembersCount(memberCount!),
            if (department.isDeleted)
              l10n.departmentArchivedLabel
            else if (!department.isActive)
              l10n.departmentInactiveLabel,
          ].join(' • '),
        ),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}
