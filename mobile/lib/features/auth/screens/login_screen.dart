import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:man_digital/core/theme/app_colors.dart';
import 'package:man_digital/core/widgets/brand.dart';
import 'package:man_digital/features/auth/models/user_model.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/l10n/app_localizations.dart';

/// Connexion « hors ligne (démo) » : sans serveur, rien n'est enregistré. Réservée aux
/// démonstrations, activée seulement avec `--dart-define=DEMO_LOGIN=true`.
const bool kDemoLogin = bool.fromEnvironment('DEMO_LOGIN');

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
    final ok = await ref
        .read(authProvider.notifier)
        .login(
          phoneNumber: _phoneController.text,
          password: _passwordController.text,
        );
    if (!mounted) return;
    if (!ok) {
      final msg =
          ref.read(authProvider).errorMessage ?? l10n.authInvalidPhoneError;
      setState(() => _errorText = msg);
      return;
    }
    // Après connexion, tout le monde arrive sur l'accueil et sa barre d'onglets.
    context.go('/');
  }

  void _submitOffline(AppLocalizations l10n) {
    final ok = ref
        .read(authProvider.notifier)
        .loginOffline(
          phoneNumber: _phoneController.text,
          password: _passwordController.text,
          role: _offlineRole,
        );
    if (!ok) {
      setState(() => _errorText = l10n.authInvalidPhoneError);
      return;
    }
    // Après connexion, tout le monde arrive sur l'accueil et sa barre d'onglets.
    context.go('/');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isLoading = ref.watch(authProvider).isLoading;
    final TextTheme textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(backgroundColor: Colors.transparent),
      extendBodyBehindAppBar: true,
      body: GoldHaloBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(child: _BrandMark()),
                    const SizedBox(height: 24),
                    Text(
                      l10n.authLoginTitle,
                      textAlign: TextAlign.center,
                      style: textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.authLoginSubtitle,
                      textAlign: TextAlign.center,
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.muted,
                      ),
                    ),
                    const SizedBox(height: 28),
                    TextField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: l10n.authPhoneLabel,
                        hintText: l10n.authPhoneHint,
                        errorText: _errorText,
                        prefixIcon: const Icon(Icons.phone_iphone_outlined),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _passwordController,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: l10n.authPasswordLabel,
                        prefixIcon: const Icon(Icons.lock_outline),
                      ),
                    ),
                    if (kDemoLogin) ...<Widget>[
                      const SizedBox(height: 14),
                      DropdownButtonFormField<UserRole>(
                        isExpanded: true,
                        initialValue: _offlineRole,
                        dropdownColor: AppColors.surfaceHigh,
                        borderRadius: BorderRadius.circular(16),
                        decoration: InputDecoration(
                          labelText: l10n.offlineLoginRoleLabel,
                          prefixIcon: const Icon(Icons.badge_outlined),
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
                          if (value != null)
                            setState(() => _offlineRole = value);
                        },
                      ),
                    ],
                    const SizedBox(height: 28),
                    if (isLoading)
                      const Center(
                        child: SizedBox(
                          height: 52,
                          child: Padding(
                            padding: EdgeInsets.all(14),
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                      )
                    else
                      GoldGradientButton(
                        label: l10n.authLoginButton,
                        icon: Icons.arrow_forward,
                        onPressed: () => _submit(l10n),
                      ),
                    if (kDemoLogin) ...<Widget>[
                      const SizedBox(height: 14),
                      OutlinedButton(
                        onPressed: isLoading
                            ? null
                            : () => _submitOffline(l10n),
                        child: Text(l10n.offlineLoginDemoButton),
                      ),
                    ],
                    const SizedBox(height: 32),
                    Text(
                      l10n.homeMotto.toUpperCase(),
                      textAlign: TextAlign.center,
                      style: textTheme.labelSmall?.copyWith(
                        color: AppColors.gold.withValues(alpha: 0.7),
                        letterSpacing: 3,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Emblème de l'application : icône du CEDC Le Chandelier.
class _BrandMark extends StatelessWidget {
  const _BrandMark();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 96,
      height: 96,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: AppColors.glassGradient,
        border: Border.all(color: AppColors.gold.withValues(alpha: 0.45)),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.gold.withValues(alpha: 0.25),
            blurRadius: 36,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: Image.asset(
          'assets/images/logo_app_icon.png',
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}
