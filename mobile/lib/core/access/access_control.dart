import 'package:man_digital/features/auth/models/user_model.dart';

/// Fonctions RBAC centrales (matrice V1). Aucune vérification de rôle dispersée.

bool canViewTreasury(UserRole? role) =>
    role == UserRole.superAdmin || role == UserRole.pastor || role == UserRole.treasurer;

bool canRecordAccountingEntry(UserRole? role) => canViewTreasury(role);

bool canViewAllTransactionsDetail(UserRole? role) => canViewTreasury(role);

bool canViewSupervision(UserRole? role) =>
    role == UserRole.superAdmin || role == UserRole.pastor;

bool canViewAuditLog(UserRole? role) => canViewSupervision(role);

bool canViewFinancialAuditOnly(UserRole? role) => canViewTreasury(role);

bool canViewOwnDonations(UserRole? role) => role != null;

bool canCreateDonation(UserRole? role) => role != null;

bool canViewAllDonations(UserRole? role) => canViewTreasury(role);

bool canSoftDeleteDonation(UserRole? role) => canViewTreasury(role);

bool canEditDonation(UserRole? role) => canViewTreasury(role);

bool canSoftDeleteTransaction(UserRole? role) => canViewTreasury(role);

bool canManageDepartments(UserRole? role) =>
    role == UserRole.superAdmin || role == UserRole.pastor || role == UserRole.secretary;

bool canConsultDepartments(UserRole? role) =>
    role != null && role != UserRole.visitor;

bool canAssignDepartmentLeader(UserRole? role) =>
    role == UserRole.superAdmin || role == UserRole.pastor;

bool canViewOwnDepartmentActivity(UserRole? role) =>
    role == UserRole.superAdmin ||
    role == UserRole.pastor ||
    role == UserRole.departmentLeader;

bool canViewMemberDirectory(UserRole? role) =>
    role == UserRole.superAdmin ||
    role == UserRole.pastor ||
    role == UserRole.secretary ||
    role == UserRole.departmentLeader;

bool canEditMemberRecord({
  required UserModel? user,
  required String targetMemberId,
}) {
  if (user == null) return false;
  if (user.role == UserRole.superAdmin ||
      user.role == UserRole.pastor ||
      user.role == UserRole.secretary) {
    return true;
  }
  return user.memberId == targetMemberId;
}

/// Création, suppression et restauration des fiches membres et familles.
bool canManageMembers(UserRole? role) =>
    role == UserRole.superAdmin ||
    role == UserRole.pastor ||
    role == UserRole.secretary;

bool canManageUsersRoles(UserRole? role) => role == UserRole.superAdmin;

// Comptabilité (mêmes règles que le serveur, routes /comptabilite).

/// Caisses, rapports, clôtures : lecture pour le pasteur, sans écriture.
bool canViewAccounting(UserRole? role) => canViewTreasury(role);

/// Opérations, transferts, taux, clôture, relevés, paiement des dépenses.
bool canWriteAccounting(UserRole? role) =>
    role == UserRole.superAdmin || role == UserRole.treasurer;

/// Comptage des offrandes d'un culte (premier ou second compteur).
bool canCountOfferings(UserRole? role) =>
    canViewTreasury(role) || role == UserRole.secretary;

bool canRequestExpense(UserRole? role) =>
    canCountOfferings(role) || role == UserRole.departmentLeader;

/// Approbation au-delà du seuil du trésorier (seuil 0 par défaut).
bool canApproveExpense(UserRole? role) =>
    role == UserRole.superAdmin || role == UserRole.pastor;

/// Accès à l'espace Comptabilité (au moins une de ses fonctions).
bool canOpenAccounting(UserRole? role) =>
    canViewAccounting(role) || canRequestExpense(role);
