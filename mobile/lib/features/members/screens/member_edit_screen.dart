import 'package:man_digital/core/widgets/form_columns.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:man_digital/core/access/access_control.dart';
import 'package:man_digital/core/utils/format.dart';
import 'package:man_digital/core/utils/uuid.dart';
import 'package:man_digital/core/widgets/access_denied_view.dart';
import 'package:man_digital/core/widgets/feedback.dart';
import 'package:man_digital/core/widgets/form_fields.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/features/members/models/family_model.dart';
import 'package:man_digital/features/members/models/member_model.dart';
import 'package:man_digital/features/members/providers/families_provider.dart';
import 'package:man_digital/features/members/providers/members_provider.dart';
import 'package:man_digital/features/members/widgets/member_labels.dart';
import 'package:man_digital/l10n/app_localizations.dart';
import 'package:man_digital/core/widgets/skeleton.dart';

class MemberEditScreen extends ConsumerStatefulWidget {
  const MemberEditScreen({super.key, this.memberId});

  final String? memberId;

  @override
  ConsumerState<MemberEditScreen> createState() => _MemberEditScreenState();
}

class _MemberEditScreenState extends ConsumerState<MemberEditScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _firstName = TextEditingController();
  final TextEditingController _lastName = TextEditingController();
  final TextEditingController _phone = TextEditingController();
  final TextEditingController _email = TextEditingController();
  MemberStatus _status = MemberStatus.visiteur;
  DateTime? _birthDate;
  DateTime? _marriageDate;
  String? _familyId;
  MemberModel? _existing;
  bool _isSaving = false;

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _phone.dispose();
    _email.dispose();
    super.dispose();
  }

  void _load(MemberModel member) {
    _existing = member;
    _firstName.text = member.firstName;
    _lastName.text = member.lastName;
    _phone.text = member.phoneNumber ?? '';
    _email.text = member.email ?? '';
    _status = member.status;
    _birthDate = member.dateOfBirth;
    _marriageDate = member.marriageDate;
    _familyId = member.familyId;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    final MemberModel? existing = _existing;
    await ref
        .read(memberRepositoryProvider)
        .saveMember(
          member: MemberModel(
            id: existing?.id ?? newUuid(),
            firstName: _firstName.text.trim(),
            lastName: _lastName.text.trim(),
            phoneNumber: normalizePhone(_phone.text),
            email: emptyToNull(_email.text),
            status: _status,
            familyId: _familyId,
            dateOfBirth: _birthDate,
            marriageDate: _marriageDate,
            // Champs absents du formulaire : conservés tels quels.
            photoUrl: existing?.photoUrl,
            campusId: existing?.campusId,
            departmentId: existing?.departmentId,
            createdAt: existing?.createdAt,
          ),
          isCreate: existing == null,
        );
    if (!mounted) return;
    showMessage(context, AppLocalizations.of(context)!.savedNotice);
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final user = ref.watch(authProvider).user;
    final String? id = widget.memberId;
    final String title = id == null
        ? l10n.memberCreateTitle
        : l10n.memberEditTitle;
    final bool canManage = canManageMembers(user?.role);
    if (id == null ? !canManage : !canEditMember(user, id)) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: const AccessDeniedView(),
      );
    }
    if (id != null && _existing == null) {
      final AsyncValue<MemberModel?> async = ref.watch(memberByIdProvider(id));
      final MemberModel? member = async.value;
      if (member == null || member.isDeleted) {
        return Scaffold(
          appBar: AppBar(title: Text(title)),
          body: Center(
            child: async.isLoading
                ? const GoldLoader()
                : Text(l10n.memberNotFound),
          ),
        );
      }
      _load(member);
    }
    final List<FamilyModel> families =
        ref.watch(familiesProvider).value ?? const <FamilyModel>[];
    final bool familyKnown = families.any((FamilyModel f) => f.id == _familyId);
    const SizedBox gap = SizedBox(height: 12);

    TextFormField nameField(TextEditingController controller, String label) {
      return TextFormField(
        controller: controller,
        maxLength: 100,
        textCapitalization: TextCapitalization.words,
        decoration: InputDecoration(labelText: label, counterText: ''),
        validator: (String? value) =>
            value!.trim().isEmpty ? l10n.treasuryFieldRequired : null,
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: <Widget>[
            FormColumns(
              children: <Widget>[
                nameField(_firstName, l10n.memberFirstNameLabel),
                gap,
                nameField(_lastName, l10n.memberLastNameLabel),
                gap,
                TextFormField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: l10n.authPhoneLabel,
                    hintText: l10n.authPhoneHint,
                  ),
                  validator: (String? value) =>
                      value!.trim().isNotEmpty && normalizePhone(value) == null
                      ? l10n.authInvalidPhoneError
                      : null,
                ),
                gap,
                TextFormField(
                  controller: _email,
                  maxLength: 255,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: l10n.memberEmailLabel,
                    counterText: '',
                  ),
                  validator: (String? value) =>
                      value!.trim().isNotEmpty && !isValidEmail(value.trim())
                      ? l10n.emailInvalid
                      : null,
                ),
                gap,
                DropdownButtonFormField<MemberStatus>(
                  initialValue: _status,
                  decoration: InputDecoration(
                    labelText: l10n.memberStatusLabel,
                    helperText: canManage ? null : l10n.memberStatusStaffOnly,
                  ),
                  items: <DropdownMenuItem<MemberStatus>>[
                    for (final MemberStatus status in MemberStatus.values)
                      DropdownMenuItem<MemberStatus>(
                        value: status,
                        child: Text(memberStatusLabel(l10n, status)),
                      ),
                  ],
                  onChanged: canManage
                      ? (MemberStatus? value) => _status = value!
                      : null,
                ),
                gap,
                DateField(
                  label: l10n.memberBirthDateLabel,
                  value: _birthDate,
                  onChanged: (DateTime? value) =>
                      setState(() => _birthDate = value),
                ),
                gap,
                DateField(
                  label: l10n.memberMarriageDateLabel,
                  value: _marriageDate,
                  onChanged: (DateTime? value) =>
                      setState(() => _marriageDate = value),
                ),
                if (canManage) ...<Widget>[
                  gap,
                  DropdownButtonFormField<String?>(
                    key: ValueKey<String>('famille-$familyKnown'),
                    initialValue: familyKnown ? _familyId : null,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: l10n.auditEntityFamily,
                      helperText: families.isEmpty
                          ? l10n.memberNoFamilyYet
                          : null,
                    ),
                    items: <DropdownMenuItem<String?>>[
                      DropdownMenuItem<String?>(child: Text(l10n.optionNone)),
                      for (final FamilyModel family in families)
                        DropdownMenuItem<String?>(
                          value: family.id,
                          child: Text(family.name),
                        ),
                    ],
                    onChanged: (String? value) => _familyId = value,
                  ),
                ],
              ],
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _isSaving ? null : _save,
              icon: const Icon(Icons.save_outlined),
              label: Text(l10n.memberSaveButton),
            ),
          ],
        ),
      ),
    );
  }
}
