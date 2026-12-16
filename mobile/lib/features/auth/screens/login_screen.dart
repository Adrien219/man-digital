import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:man_digital/features/auth/models/user_model.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/features/members/providers/members_provider.dart';
import 'package:man_digital/l10n/app_localizations.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _phoneController = TextEditingController(text: '+243');
  final _passwordController = TextEditingController();
  UserRole _offlineRole = UserRole.secretary;
  String? _errorText;

  @override
  void dispose() {
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  String _roleLabel(AppLocalizations l10n, UserRole role) {
    switch (role) {
      case UserRole.superAdmin:
        return l10n.offlineLoginRoleSuperAdmin;
      case UserRole.pastor:
        return l10n.offlineLoginRolePastor;
      case UserRole.treasurer:
        return l10n.offlineLoginRoleTreasurer;
      case UserRole.secretary:
        return l10n.offlineLoginRoleSecretary;
      case UserRole.departmentLeader:
        return l10n.offlineLoginRoleDepartmentLeader;
      case UserRole.member:
        return l10n.offlineLoginRoleMember;
      case UserRole.visitor:
        return l10n.offlineLoginRoleVisitor;
    }
  }

  Future<void> _submit(AppLocalizations l10n) async {
    setState(() => _errorText = null);
    final ok = await ref.read(authProvider.notifier).login(
          phoneNumber: _phoneController.text,
          password: _passwordController.text,
        );
    if (!mounted) return;
    if (!ok) {
      final msg = ref.read(authProvider).errorMessage ?? l10n.authInvalidPhoneError;
      setState(() => _errorText = msg);
      return;
    }
    final user = ref.read(authProvider).user;
    if (user != null && canViewDirectory(user.role)) {
      context.go('/admin');
    } else {
      context.go('/');
    }
  }

  void _submitOffline(AppLocalizations l10n) {
    final ok = ref.read(authProvider.notifier).loginOffline(
          phoneNumber: _phoneController.text,
          password: _passwordController.text,
          role: _offlineRole,
        );
    if (!ok) {
      setState(() => _errorText = l10n.authInvalidPhoneError);
      return;
    }
    final user = ref.read(authProvider).user;
    if (user != null && canViewDirectory(user.role)) {
      context.go('/admin');
    } else {
      context.go('/');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isLoading = ref.watch(authProvider).isLoading;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.authLoginTitle)),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: l10n.authPhoneLabel,
                hintText: l10n.authPhoneHint,
                errorText: _errorText,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _passwordController,
              obscureText: true,
              decoration: InputDecoration(labelText: l10n.authPasswordLabel),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<UserRole>(
              initialValue: _offlineRole,
              decoration: InputDecoration(
                labelText: l10n.offlineLoginRoleLabel,
                border: const OutlineInputBorder(),
              ),
              items: UserRole.values
                  .map(
                    (UserRole role) => DropdownMenuItem<UserRole>(
                      value: role,
                      child: Text(_roleLabel(l10n, role)),
                    ),
                  )
                  .toList(growable: false),
              onChanged: (UserRole? value) {
                if (value != null) setState(() => _offlineRole = value);
              },
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: isLoading ? null : () => _submit(l10n),
              child: isLoading
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(l10n.authLoginButton),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: isLoading ? null : () => _submitOffline(l10n),
              child: Text(l10n.offlineLoginDemoButton),
            ),
          ],
        ),
      ),
    );
  }
}
