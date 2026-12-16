import 'package:flutter/material.dart';
import 'package:man_digital/features/departments/models/department_model.dart';
import 'package:man_digital/l10n/app_localizations.dart';

class DepartmentCard extends StatelessWidget {
  const DepartmentCard({super.key, required this.department, this.onTap, this.onArchive});

  final DepartmentModel department;
  final VoidCallback? onTap;
  final VoidCallback? onArchive;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final hasLeader = (department.leaderUserId ?? department.leaderMemberId) != null;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        onTap: onTap,
        title: Text(department.name),
        subtitle: Text(
          hasLeader ? l10n.departmentLeaderLabel : l10n.supervisionKpiDepartmentsNoLeader,
          style: theme.textTheme.bodySmall,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!department.isActive)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Text(l10n.departmentArchivedLabel, style: theme.textTheme.labelSmall),
              ),
            if (onArchive != null)
              IconButton(
                icon: const Icon(Icons.archive_outlined),
                tooltip: l10n.departmentArchiveButton,
                onPressed: onArchive,
              ),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }
}
