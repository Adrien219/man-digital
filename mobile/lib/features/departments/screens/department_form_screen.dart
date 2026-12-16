import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:man_digital/core/access/access_control.dart';
import 'package:man_digital/core/database/app_database.dart';
import 'package:man_digital/core/widgets/access_denied_view.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/features/departments/providers/departments_provider.dart';
import 'package:man_digital/l10n/app_localizations.dart';

class DepartmentFormScreen extends ConsumerStatefulWidget {
  const DepartmentFormScreen({super.key, this.departmentId});
  final String? departmentId;

  @override
  ConsumerState<DepartmentFormScreen> createState() => _DepartmentFormScreenState();
}

class _DepartmentFormScreenState extends ConsumerState<DepartmentFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _leaderId = TextEditingController();
  bool _isActive = true;
  bool _loading = false;
  bool _loaded = false;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _leaderId.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final user = ref.watch(authProvider).user;
    if (!canManageDepartments(user?.role)) {
      return Scaffold(appBar: AppBar(title: Text(l10n.departmentCreateTitle)), body: const AccessDeniedView());
    }
    final isEdit = widget.departmentId != null;
    final depAsync = isEdit ? ref.watch(departmentByIdProvider(widget.departmentId!)) : null;
    if (isEdit && depAsync != null) {
      depAsync.whenData((d) {
        if (!_loaded && d != null) {
          _loaded = true;
          _name.text = d.name;
          _description.text = d.description ?? '';
          _leaderId.text = d.leaderMemberId ?? d.leaderUserId ?? '';
          _isActive = d.isActive;
        }
      });
    }
    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? l10n.departmentEditTitle : l10n.departmentCreateTitle)),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                controller: _name,
                decoration: InputDecoration(labelText: l10n.departmentNameLabel, border: const OutlineInputBorder()),
                validator: (v) => (v == null || v.trim().isEmpty) ? l10n.departmentNameRequired : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _description,
                decoration: InputDecoration(labelText: l10n.departmentDescriptionLabel, border: const OutlineInputBorder()),
                maxLines: 2,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _leaderId,
                enabled: canAssignDepartmentLeader(user?.role),
                decoration: InputDecoration(
                  labelText: l10n.departmentLeaderIdLabel,
                  helperText: l10n.departmentLeaderIdHint,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                value: _isActive,
                onChanged: (v) => setState(() => _isActive = v),
                title: Text(l10n.departmentActiveLabel),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _loading
                    ? null
                    : () async {
                        if (!_formKey.currentState!.validate()) return;
                        setState(() => _loading = true);
                        try {
                          await ref.read(departmentsProvider.notifier).save(
                                id: widget.departmentId,
                                name: _name.text,
                                description: _description.text,
                                leaderMemberId: _leaderId.text,
                                isActive: _isActive,
                              );
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.departmentSaved)));
                          context.pop();
                        } catch (e) {
                          if (!context.mounted) return;
                          final msg = e.toString().contains('department_name_duplicate')
                              ? l10n.departmentNameDuplicate
                              : l10n.financeGenericError;
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
                        } finally {
                          if (mounted) setState(() => _loading = false);
                        }
                      },
                child: Text(l10n.departmentSaveButton),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

final departmentByIdProvider = FutureProvider.family((ref, String id) async {
  return ref.watch(appDatabaseProvider).getDepartmentById(id);
});
