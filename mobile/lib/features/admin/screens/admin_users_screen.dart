import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:man_digital/core/access/access_control.dart';
import 'package:man_digital/core/network/authed_api.dart';
import 'package:man_digital/core/utils/format.dart';
import 'package:man_digital/core/widgets/access_denied_view.dart';
import 'package:man_digital/core/widgets/feedback.dart';
import 'package:man_digital/features/auth/models/user_model.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/features/auth/widgets/role_label.dart';
import 'package:man_digital/features/members/models/member_model.dart';
import 'package:man_digital/features/members/providers/members_provider.dart';
import 'package:man_digital/features/members/widgets/member_picker.dart';
import 'package:man_digital/l10n/app_localizations.dart';
import 'package:man_digital/core/theme/app_colors.dart';
import 'package:man_digital/core/widgets/skeleton.dart';

/// Comptes et rôles, lus et écrits sur le serveur (super administrateur).
final adminUsersProvider = FutureProvider<List<Map<String, dynamic>>>((
  ref,
) async {
  final Response<Map<String, dynamic>> response = await ref
      .watch(authedApiProvider)
      .send(
        (Dio dio) => dio.get<Map<String, dynamic>>(
          '/admin/users',
          queryParameters: <String, int>{'page': 1, 'size': 100},
        ),
      );
  final Map<String, dynamic> data = response.data ?? <String, dynamic>{};
  return (data['items'] as List<dynamic>? ?? <dynamic>[])
      .map((dynamic e) => Map<String, dynamic>.from(e as Map))
      .toList(growable: false);
});

/// Rôles qu'un compte peut recevoir depuis l'application.
const List<UserRole> _assignableRoles = <UserRole>[
  UserRole.superAdmin,
  UserRole.pastor,
  UserRole.treasurer,
  UserRole.secretary,
  UserRole.departmentLeader,
  UserRole.member,
  UserRole.visitor,
];

class AdminUsersScreen extends ConsumerWidget {
  const AdminUsersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final UserModel? user = ref.watch(authProvider).user;
    final AsyncValue<List<Map<String, dynamic>>> async = ref.watch(
      adminUsersProvider,
    );
    if (user == null || !canViewDirectory(user.role)) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.adminUsersShortTitle)),
        body: const AccessDeniedView(),
      );
    }
    final bool canManage = canManageUsersRoles(user.role);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.adminUsersTitle),
        actions: <Widget>[
          IconButton(
            tooltip: l10n.actionRefresh,
            onPressed: () => ref.invalidate(adminUsersProvider),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: canManage
          ? FloatingActionButton.extended(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => const _UserDialog(),
              ),
              icon: const Icon(Icons.person_add_alt_1),
              label: Text(l10n.adminUserNewTitle),
            )
          : null,
      body: async.when(
        loading: () => const SkeletonList(),
        error: (Object error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              l10n.adminUsersUnavailable(_detail(error)),
              textAlign: TextAlign.center,
            ),
          ),
        ),
        data: (List<Map<String, dynamic>> items) => ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          itemCount: items.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (BuildContext context, int index) {
            final Map<String, dynamic> account = items[index];
            final bool active = account['is_active'] == true;
            final UserRole role = UserRole.fromValue(
              (account['role'] ?? '').toString(),
            );
            return Card(
              child: ListTile(
                leading: Icon(
                  active
                      ? Icons.verified_user_outlined
                      : Icons.person_off_outlined,
                  color: active
                      ? AppPalette.of(context).success
                      : Theme.of(context).colorScheme.outline,
                ),
                // Nom de la fiche membre liée quand il existe, numéro sinon.
                title: Text(
                  (account['display_name'] ?? account['phone_number'] ?? '')
                      .toString(),
                ),
                subtitle: Text(
                  <String>[
                    if (account['display_name'] != null)
                      (account['phone_number'] ?? '').toString(),
                    l10n.adminUserRoleStatus(
                      roleLabel(l10n, role),
                      active ? l10n.adminUserActive : l10n.adminUserInactive,
                    ),
                  ].join('\n'),
                ),
                trailing: canManage ? const Icon(Icons.edit_outlined) : null,
                onTap: canManage
                    ? () => showDialog<void>(
                        context: context,
                        builder: (_) => _UserDialog(account: account),
                      )
                    : null,
              ),
            );
          },
        ),
      ),
    );
  }
}

String _detail(Object error) {
  final Object? data = error is DioException ? error.response?.data : null;
  if (data is Map && data['detail'] is String) return data['detail'] as String;
  return error is DioException ? (error.message ?? error.type.name) : '$error';
}

class _UserDialog extends ConsumerStatefulWidget {
  const _UserDialog({this.account});

  /// `null` pour créer un compte.
  final Map<String, dynamic>? account;

  @override
  ConsumerState<_UserDialog> createState() => _UserDialogState();
}

class _UserDialogState extends ConsumerState<_UserDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _phone = TextEditingController(
    text: (widget.account?['phone_number'] ?? '+243').toString(),
  );
  final TextEditingController _password = TextEditingController();
  late UserRole _role = UserRole.fromValue(
    (widget.account?['role'] ?? UserRole.secretary.value).toString(),
  );
  late bool _active = widget.account?['is_active'] != false;
  late String? _memberId = widget.account?['member_id']?.toString();
  bool _resetPassword = false;
  bool _isSaving = false;
  String? _error;

  @override
  void dispose() {
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  bool get _isSelf =>
      widget.account != null &&
      widget.account!['id'] == ref.read(authProvider).user?.id;

  Future<void> _submit() async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    if (!_formKey.currentState!.validate()) return;
    final Map<String, dynamic> account = widget.account ?? <String, dynamic>{};
    final bool creating = widget.account == null;
    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      final AuthedApi api = ref.read(authedApiProvider);
      if (creating) {
        await api.send(
          (Dio dio) => dio.post<Map<String, dynamic>>(
            '/admin/users',
            data: <String, dynamic>{
              'phone_number': _phone.text.trim(),
              'password': _password.text,
              'role': _role.value,
              'is_active': _active,
              'member_id': ?_memberId,
            },
          ),
        );
      } else {
        // Seuls les champs modifiés partent au serveur.
        final Map<String, dynamic> changes = <String, dynamic>{
          if (_phone.text.trim() != account['phone_number'])
            'phone_number': _phone.text.trim(),
          if (_resetPassword) 'password': _password.text,
          if (_role.value != account['role']) 'role': _role.value,
          if (_active != (account['is_active'] == true)) 'is_active': _active,
          if (_memberId != account['member_id']?.toString())
            'member_id': _memberId,
        };
        if (changes.isNotEmpty) {
          await api.send(
            (Dio dio) => dio.patch<Map<String, dynamic>>(
              '/admin/users/${account['id']}',
              data: changes,
            ),
          );
        }
      }
      ref.invalidate(adminUsersProvider);
      if (!mounted) return;
      showMessage(
        context,
        creating ? l10n.adminUserCreated : l10n.adminUserUpdated,
      );
      Navigator.of(context).pop();
    } on DioException catch (error) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _error = _detail(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final bool creating = widget.account == null;
    final List<MemberModel> members =
        ref.watch(allMembersProvider).value ?? const <MemberModel>[];
    final String? memberName = _memberId == null
        ? null
        : members
              .where((MemberModel m) => m.id == _memberId)
              .firstOrNull
              ?.fullName;

    return AlertDialog(
      title: Text(
        creating
            ? l10n.adminUserNewTitle
            : l10n.adminUserEditTitle(
                (widget.account!['phone_number'] ?? '').toString(),
              ),
      ),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: l10n.adminUserPhoneLabel,
                  hintText: l10n.authPhoneHint,
                ),
                validator: (String? value) =>
                    normalizePhone(value ?? '') == _phone.text.trim() &&
                        RegExp(r'^\+243[0-9]{9}$').hasMatch(value!.trim())
                    ? null
                    : l10n.authInvalidPhoneError,
              ),
              if (creating || _resetPassword) ...<Widget>[
                const SizedBox(height: 12),
                TextFormField(
                  controller: _password,
                  obscureText: true,
                  maxLength: 128,
                  decoration: InputDecoration(
                    labelText: l10n.adminUserPasswordLabel,
                    counterText: '',
                  ),
                  validator: (String? value) =>
                      (value ?? '').length < 8 ? l10n.passwordTooShort : null,
                ),
              ] else
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => setState(() => _resetPassword = true),
                    icon: const Icon(Icons.lock_reset),
                    label: Text(l10n.adminUserResetPassword),
                  ),
                ),
              const SizedBox(height: 12),
              DropdownButtonFormField<UserRole>(
                initialValue: _role,
                decoration: InputDecoration(labelText: l10n.adminUserRoleLabel),
                items: <DropdownMenuItem<UserRole>>[
                  for (final UserRole role in _assignableRoles)
                    DropdownMenuItem<UserRole>(
                      value: role,
                      child: Text(roleLabel(l10n, role)),
                    ),
                ],
                onChanged: _isSelf
                    ? null
                    : (UserRole? value) => setState(() => _role = value!),
              ),
              const SizedBox(height: 12),
              InputDecorator(
                decoration: InputDecoration(
                  labelText: l10n.adminUserMemberLabel,
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(child: Text(memberName ?? l10n.notProvided)),
                    IconButton(
                      tooltip: l10n.memberPickTooltip,
                      icon: const Icon(Icons.person_search_outlined),
                      onPressed: () async {
                        final MemberModel? picked = await pickMember(context);
                        if (picked != null) {
                          setState(() => _memberId = picked.id);
                        }
                      },
                    ),
                    if (_memberId != null)
                      IconButton(
                        tooltip: l10n.actionClear,
                        icon: const Icon(Icons.link_off),
                        onPressed: () => setState(() => _memberId = null),
                      ),
                  ],
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.adminUserActiveLabel),
                value: _active,
                onChanged: _isSelf
                    ? null
                    : (bool value) => setState(() => _active = value),
              ),
              if (_isSelf) Text(l10n.adminUserSelfNotice),
              if (_error != null) ...<Widget>[
                const SizedBox(height: 8),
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
