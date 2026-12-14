import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:man_digital/features/auth/screens/login_screen.dart';
import 'package:man_digital/features/admin/screens/admin_dashboard_screen.dart';
import 'package:man_digital/features/admin/screens/admin_families_screen.dart';
import 'package:man_digital/features/admin/screens/admin_users_screen.dart';
import 'package:man_digital/features/admin/screens/admin_audit_screen.dart';
import 'package:man_digital/features/finance/screens/donation_form_screen.dart';
import 'package:man_digital/features/finance/screens/donations_history_screen.dart';
import 'package:man_digital/features/finance/screens/treasurer_dashboard_screen.dart';
import 'package:man_digital/features/home/screens/home_screen.dart';
import 'package:man_digital/features/members/screens/directory_screen.dart';
import 'package:man_digital/features/members/screens/member_detail_screen.dart';
import 'package:man_digital/features/members/screens/member_edit_screen.dart';
import 'package:man_digital/features/members/screens/profile_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/',
    routes: <RouteBase>[
      GoRoute(path: '/', builder: (context, state) => const HomeScreen()),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(path: '/admin', builder: (context, state) => const AdminDashboardScreen()),
      GoRoute(path: '/admin/families', builder: (context, state) => const AdminFamiliesScreen()),
      GoRoute(path: '/admin/users', builder: (context, state) => const AdminUsersScreen()),
      GoRoute(path: '/admin/audit', builder: (context, state) => const AdminAuditScreen()),
      GoRoute(path: '/profile', builder: (context, state) => const ProfileScreen()),
      GoRoute(path: '/members', builder: (context, state) => const DirectoryScreen()),
      GoRoute(path: '/members/new', builder: (context, state) => const MemberEditScreen()),
      GoRoute(
        path: '/members/:id',
        builder: (context, state) => MemberDetailScreen(memberId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/members/:id/edit',
        builder: (context, state) => MemberEditScreen(memberId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/finance/donate',
        builder: (context, state) => const DonationFormScreen(),
      ),
      GoRoute(
        path: '/finance/history',
        builder: (context, state) => const DonationsHistoryScreen(),
      ),
      GoRoute(
        path: '/finance/treasury',
        builder: (context, state) => const TreasurerDashboardScreen(),
      ),
    ],
  );
});




