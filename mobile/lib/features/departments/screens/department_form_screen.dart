import 'package:man_digital/core/widgets/form_columns.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:man_digital/core/access/access_control.dart';
import 'package:man_digital/core/widgets/access_denied_view.dart';
import 'package:man_digital/core/widgets/feedback.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/features/departments/models/department_model.dart';
import 'package:man_digital/features/departments/providers/departments_provider.dart';
import 'package:man_digital/features/members/widgets/member_picker.dart';
import 'package:man_digital/l10n/app_localizations.dart';
import 'package:man_digital/core/widgets/skeleton.dart';

class DepartmentFormScreen extends ConsumerStatefulWidget {
  const DepartmentFormScreen({super.key, this.departmentId});

  final String? departmentId;

  @override
  ConsumerState<DepartmentFormScreen> createState() =>
      _DepartmentFormScreenState();
}

class _DepartmentFormScreenState extends ConsumerState<DepartmentFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _description = TextEditingController();
  String? _leaderMemberId;
  String? _leaderUserId;
  bool _isActive = true;
  bool _isSaving = false;
  bool _loaded = false;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      await ref
          .read(departmentsProvider.notifier)
          .save(
            id: widget.departmentId,
            name: _name.text,
            description: _description.text,
            leaderMemberId: _leaderMemberId,
            leaderUserId: _leaderUserId,
            isActive: _isActive,
          );
      if (!mounted) return;
      showMessage(context, l10n.departmentSaved);
      context.pop();
    } on StateError catch (error) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      showMessage(
        context,
        error.message == 'department_name_duplicate'
            ? l10n.departmentNameDuplicate
            : l10n.financeGenericError,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final role = ref.watch(authProvider).user?.role;
    final String? id = widget.departmentId;
    final String title = id == null
        ? l10n.departmentCreateTitle
        : l10n.departmentEditTitle;
    if (!canManageDepartments(role)) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: const AccessDeniedView(),
      );
    }
    if (id != null && !_loaded) {
      final AsyncValue<DepartmentModel?> async = ref.watch(
        departmentByIdProvider(id),
      );
      final DepartmentModel? department = async.value;
      if (department == null) {
        return Scaffold(
          appBar: AppBar(title: Text(title)),
          body: Center(
            child: async.isLoading
                ? const GoldLoader()
                : Text(l10n.recordNotFound),
          ),
        );
      }
      _loaded = true;
      _name.text = department.name;
      _description.text = department.description ?? '';
      _leaderMemberId = department.leaderMemberId;
      _leaderUserId = department.leaderUserId;
      _isActive = department.isActive;
    }
    final bool canAssign = canAssignDepartmentLeader(role);

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            FormColumns(
              children: <Widget>[
                TextFormField(
                  controller: _name,
                  maxLength: 150,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: l10n.departmentNameLabel,
                    counterText: '',
                  ),
                  validator: (String? value) => value!.trim().isEmpty
                      ? l10n.departmentNameRequired
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _description,
                  maxLines: 3,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: l10n.departmentDescriptionLabel,
                  ),
                ),
                const SizedBox(height: 12),
                MemberField(
                  label: l10n.departmentLeaderRoleLabel,
                  memberId: _leaderMemberId,
                  enabled: canAssign,
                  helperText: canAssign
                      ? null
                      : l10n.departmentLeaderPastorOnly,
                  onChanged: (String? value) => setState(() {
                    _leaderMemberId = value;
                    _leaderUserId = null;
                  }),
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _isActive,
                  onChanged: (bool value) => setState(() => _isActive = value),
                  title: Text(l10n.departmentActiveLabel),
                ),
              ],
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _isSaving ? null : _save,
              icon: const Icon(Icons.save_outlined),
              label: Text(l10n.departmentSaveButton),
            ),
          ],
        ),
      ),
    );
  }
}
