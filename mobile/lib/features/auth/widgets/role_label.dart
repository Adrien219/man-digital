import 'package:man_digital/features/auth/models/user_model.dart';
import 'package:man_digital/l10n/app_localizations.dart';

String roleLabel(AppLocalizations l10n, UserRole role) => switch (role) {
      UserRole.superAdmin => l10n.offlineLoginRoleSuperAdmin,
      UserRole.pastor => l10n.offlineLoginRolePastor,
      UserRole.treasurer => l10n.offlineLoginRoleTreasurer,
      UserRole.secretary => l10n.offlineLoginRoleSecretary,
      UserRole.departmentLeader => l10n.offlineLoginRoleDepartmentLeader,
      UserRole.member => l10n.offlineLoginRoleMember,
      UserRole.visitor => l10n.offlineLoginRoleVisitor,
    };
