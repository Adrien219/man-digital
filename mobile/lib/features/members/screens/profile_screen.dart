import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:man_digital/core/actions/device_actions.dart';
import 'package:man_digital/core/network/authed_api.dart';
import 'package:man_digital/core/widgets/feedback.dart';
import 'package:man_digital/core/widgets/form_fields.dart';
import 'package:man_digital/features/auth/models/user_model.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/features/auth/widgets/role_label.dart';
import 'package:man_digital/l10n/app_localizations.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final AuthState auth = ref.watch(authProvider);
    final UserModel? user = auth.user;
    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.profileTitle)),
        body: Center(
          child: FilledButton(
            onPressed: () => context.push('/login'),
            child: Text(l10n.authLoginButton),
          ),
        ),
      );
    }

    Future<void> copyPhone() async {
      await ref.read(deviceActionsProvider).copy(user.phoneNumber);
      if (context.mounted) showMessage(context, l10n.copiedNotice);
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.profileTitle)),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: <Widget>[
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              user.label,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            subtitle: user.displayName == null ? null : Text(user.phoneNumber),
            trailing: IconButton(
              tooltip: l10n.actionCopy,
              icon: const Icon(Icons.copy_outlined),
              onPressed: copyPhone,
            ),
          ),
          InfoRow(
            label: l10n.adminUserRoleLabel,
            value: roleLabel(l10n, user.role),
          ),
          if (user.memberId != null)
            InfoRow(
              label: l10n.memberDetailTitle,
              value: l10n.profileOpenMember,
              onTap: () => context.push('/members/${user.memberId}'),
            )
          else
            InfoRow(label: l10n.memberDetailTitle, value: l10n.profileNoMember),
          const SizedBox(height: 16),
          FilledButton.tonalIcon(
            onPressed: auth.isOnline
                ? () => showDialog<void>(
                    context: context,
                    builder: (_) => const _ChangePasswordDialog(),
                  )
                : null,
            icon: const Icon(Icons.lock_reset),
            label: Text(l10n.changePasswordTitle),
          ),
          if (!auth.isOnline) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              l10n.demoModeNotice,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: () {
              ref.read(authProvider.notifier).logout();
              context.go('/login');
            },
            icon: const Icon(Icons.logout),
            label: Text(l10n.authLogoutButton),
          ),
        ],
      ),
    );
  }
}

class _ChangePasswordDialog extends ConsumerStatefulWidget {
  const _ChangePasswordDialog();

  @override
  ConsumerState<_ChangePasswordDialog> createState() =>
      _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends ConsumerState<_ChangePasswordDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _current = TextEditingController();
  final TextEditingController _new = TextEditingController();
  final TextEditingController _confirm = TextEditingController();
  bool _isSaving = false;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      await ref
          .read(authedApiProvider)
          .send(
            (Dio dio) => dio.post<void>(
              '/auth/change-password',
              data: <String, String>{
                'current_password': _current.text,
                'new_password': _new.text,
              },
            ),
          );
      if (!mounted) return;
      showMessage(context, l10n.changePasswordDone);
      Navigator.of(context).pop();
    } on DioException catch (error) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _error = serverMessage(error) ?? l10n.serverUnavailable;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    TextFormField field(
      TextEditingController controller,
      String label,
      String? Function(String value) validate,
    ) {
      return TextFormField(
        controller: controller,
        obscureText: true,
        maxLength: 128,
        decoration: InputDecoration(labelText: label, counterText: ''),
        validator: (String? value) => validate(value!),
      );
    }

    return AlertDialog(
      title: Text(l10n.changePasswordTitle),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              field(
                _current,
                l10n.currentPasswordLabel,
                (String value) =>
                    value.isEmpty ? l10n.treasuryFieldRequired : null,
              ),
              const SizedBox(height: 12),
              field(
                _new,
                l10n.newPasswordLabel,
                (String value) =>
                    value.length < 8 ? l10n.passwordTooShort : null,
              ),
              const SizedBox(height: 12),
              field(
                _confirm,
                l10n.confirmPasswordLabel,
                (String value) =>
                    value != _new.text ? l10n.passwordMismatch : null,
              ),
              if (_error != null) ...<Widget>[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.actionCancel),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _submit,
          child: Text(l10n.actionSave),
        ),
      ],
    );
  }
}
