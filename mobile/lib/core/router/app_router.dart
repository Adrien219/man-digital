import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/widgets.dart';
import 'package:man_digital/features/accounting/screens/accounting_home_screen.dart';
import 'package:man_digital/features/accounting/screens/count_sheets_screen.dart';
import 'package:man_digital/features/accounting/screens/expenses_screen.dart';
import 'package:man_digital/features/accounting/screens/ledger_screens.dart';
import 'package:man_digital/features/accounting/screens/report_screens.dart';
import 'package:man_digital/features/accounting/screens/accounting_settings_screen.dart';
import 'package:man_digital/features/accounting/screens/pending_donations_screen.dart';
import 'package:man_digital/features/accounting/screens/statements_screen.dart';
import 'package:man_digital/core/access/access_control.dart';
import 'package:man_digital/core/router/app_shell.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/features/auth/screens/login_screen.dart';
import 'package:man_digital/features/admin/screens/admin_dashboard_screen.dart';
import 'package:man_digital/features/admin/screens/admin_families_screen.dart';
import 'package:man_digital/features/admin/screens/admin_users_screen.dart';
import 'package:man_digital/features/admin/screens/family_detail_screen.dart';
import 'package:man_digital/features/admin/screens/admin_audit_screen.dart';
import 'package:man_digital/features/audit/screens/audit_log_screen.dart';
import 'package:man_digital/features/departments/screens/department_detail_screen.dart';
import 'package:man_digital/features/departments/screens/department_form_screen.dart';
import 'package:man_digital/features/departments/screens/departments_list_screen.dart';
import 'package:man_digital/features/finance/screens/donation_form_screen.dart';
import 'package:man_digital/features/finance/screens/donations_history_screen.dart';
import 'package:man_digital/features/finance/screens/treasurer_dashboard_screen.dart';
import 'package:man_digital/features/home/screens/home_screen.dart';
import 'package:man_digital/features/members/screens/directory_screen.dart';
import 'package:man_digital/features/members/screens/member_detail_screen.dart';
import 'package:man_digital/features/members/screens/member_edit_screen.dart';
import 'package:man_digital/features/members/screens/profile_screen.dart';
import 'package:man_digital/features/notifications/screens/notifications_screen.dart';
import 'package:man_digital/features/supervision/screens/supervision_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/',
    redirect: (context, state) {
      final user = ref.read(authProvider).user;
      final loc = state.matchedLocation;
      // Un seul espace finances : l'ancien tableau de bord trésorier mène à la
      // Comptabilité (caisses, journal, dons à encaisser).
      if (loc == '/finance/treasury') {
        return canViewTreasury(user?.role) ? '/comptabilite' : '/';
      }
      if (loc == '/supervision' && !canViewSupervision(user?.role)) return '/';
      if (loc == '/audit' &&
          !canViewAuditLog(user?.role) &&
          !canViewFinancialAuditOnly(user?.role)) {
        return '/';
      }
      if (loc.startsWith('/finance/donations/') && !canEditDonation(user?.role))
        return '/';
      if (loc == '/members/new' && !canManageMembers(user?.role))
        return '/members';
      if ((loc == '/departments/new' ||
              loc.endsWith('/edit') && loc.startsWith('/departments/')) &&
          !canManageDepartments(user?.role))
        return '/departments';
      if (loc.startsWith('/departments') && !canConsultDepartments(user?.role))
        return '/';
      if (loc.startsWith('/admin') && !canViewMemberDirectory(user?.role))
        return '/';
      return null;
    },
    routes: <RouteBase>[
      // Onglets de la barre de navigation : une branche par onglet,
      // dans l'ordre de [ShellTab].
      StatefulShellRoute(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        navigatorContainerBuilder: (context, navigationShell, children) =>
            FadingBranchContainer(
              currentIndex: navigationShell.currentIndex,
              children: children,
            ),
        branches: <StatefulShellBranch>[
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/',
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/members',
                builder: (context, state) => DirectoryScreen(
                  key: ValueKey<String?>(state.uri.queryParameters['status']),
                  initialStatus: state.uri.queryParameters['status'],
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/departments',
                builder: (context, state) => const DepartmentsListScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/finance/history',
                builder: (context, state) => const DonationsHistoryScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/profile',
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      // Écrans de détail et formulaires : par-dessus la barre de navigation.
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(
        path: '/notifications',
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/members/new',
        builder: (context, state) => const MemberEditScreen(memberId: null),
      ),
      GoRoute(
        path: '/members/:id',
        builder: (context, state) =>
            MemberDetailScreen(memberId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/members/:id/edit',
        builder: (context, state) =>
            MemberEditScreen(memberId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/finance/donate',
        builder: (context, state) => const DonationFormScreen(),
      ),
      GoRoute(
        path: '/finance/donations/:id/edit',
        builder: (context, state) =>
            DonationFormScreen(donationId: state.pathParameters['id']),
      ),
      GoRoute(
        path: '/finance/treasury',
        builder: (context, state) => const TreasurerDashboardScreen(),
      ),
      GoRoute(
        path: '/comptabilite',
        builder: (context, state) => const AccountingHomeScreen(),
      ),
      GoRoute(
        path: '/comptabilite/bordereaux',
        builder: (context, state) => const CountSheetsScreen(),
      ),
      GoRoute(
        path: '/comptabilite/depenses',
        builder: (context, state) => const ExpensesScreen(),
      ),
      GoRoute(
        path: '/comptabilite/operations',
        builder: (context, state) =>
            OperationsScreen(accountId: state.uri.queryParameters['caisse']),
      ),
      GoRoute(
        path: '/comptabilite/rapport',
        builder: (context, state) => const MonthlyReportScreen(),
      ),
      GoRoute(
        path: '/comptabilite/taux',
        builder: (context, state) => const ExchangeRatesScreen(),
      ),
      GoRoute(
        path: '/comptabilite/clotures',
        builder: (context, state) => const ClosingScreen(),
      ),
      GoRoute(
        path: '/comptabilite/releves',
        builder: (context, state) => const StatementsScreen(),
      ),
      GoRoute(
        path: '/comptabilite/parametres',
        builder: (context, state) => const AccountingSettingsScreen(),
      ),
      GoRoute(
        path: '/comptabilite/dons-a-encaisser',
        builder: (context, state) => const PendingDonationsScreen(),
      ),
      GoRoute(
        path: '/comptabilite/attestation',
        builder: (context, state) => const AnnualStatementScreen(),
      ),
      GoRoute(
        path: '/departments/new',
        builder: (context, state) => const DepartmentFormScreen(),
      ),
      GoRoute(
        path: '/departments/:id',
        builder: (context, state) =>
            DepartmentDetailScreen(departmentId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/departments/:id/edit',
        builder: (context, state) =>
            DepartmentFormScreen(departmentId: state.pathParameters['id']),
      ),
      GoRoute(
        path: '/supervision',
        builder: (context, state) => const SupervisionScreen(),
      ),
      GoRoute(
        path: '/audit',
        builder: (context, state) => const AuditLogScreen(),
      ),
      GoRoute(
        path: '/admin',
        builder: (context, state) => const AdminDashboardScreen(),
      ),
      GoRoute(
        path: '/admin/families',
        builder: (context, state) => const AdminFamiliesScreen(),
      ),
      GoRoute(
        path: '/admin/families/:id',
        builder: (context, state) =>
            FamilyDetailScreen(familyId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/admin/users',
        builder: (context, state) => const AdminUsersScreen(),
      ),
      GoRoute(
        path: '/admin/audit',
        builder: (context, state) => const AdminAuditScreen(),
      ),
    ],
  );
});
