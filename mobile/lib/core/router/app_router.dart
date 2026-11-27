import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:man_digital/features/auth/screens/login_screen.dart';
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
],
);
});
