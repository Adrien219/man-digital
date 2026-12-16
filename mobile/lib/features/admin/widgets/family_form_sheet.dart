import 'package:man_digital/core/widgets/form_columns.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:man_digital/core/utils/format.dart';
import 'package:man_digital/core/widgets/feedback.dart';
import 'package:man_digital/features/members/models/family_model.dart';
import 'package:man_digital/features/members/providers/families_provider.dart';
import 'package:man_digital/features/members/widgets/member_picker.dart';
import 'package:man_digital/l10n/app_localizations.dart';

/// Création d'une famille, ou modification de [family].
Future<void> showFamilyForm(BuildContext context, {FamilyModel? family}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _FamilyFormSheet(family: family),
  );
}

class _FamilyFormSheet extends ConsumerStatefulWidget {
  const _FamilyFormSheet({this.family});

  final FamilyModel? family;

  @override
  ConsumerState<_FamilyFormSheet> createState() => _FamilyFormSheetState();
}

class _FamilyFormSheetState extends ConsumerState<_FamilyFormSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _name = TextEditingController(
    text: widget.family?.name,
  );
  late final TextEditingController _address = TextEditingController(
    text: widget.family?.address,
  );
  late String? _headMemberId = widget.family?.headMemberId;
  bool _isSaving = false;

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    await ref
        .read(familiesProvider.notifier)
        .save(
          existing: widget.family,
          name: _name.text.trim(),
          address: emptyToNull(_address.text),
          headMemberId: _headMemberId,
        );
    if (!mounted) return;
    showMessage(context, AppLocalizations.of(context)!.adminFamilySaved);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              widget.family == null
                  ? l10n.adminFamilyNewTitle
                  : l10n.familyEditTitle,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            FormColumns(
              children: <Widget>[
                TextFormField(
                  controller: _name,
                  maxLength: 150,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: l10n.adminFamilyNameLabel,
                    counterText: '',
                  ),
                  validator: (String? value) =>
                      value!.trim().isEmpty ? l10n.treasuryFieldRequired : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _address,
                  maxLines: 2,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: l10n.adminFamilyAddressLabel,
                  ),
                ),
                const SizedBox(height: 12),
                MemberField(
                  label: l10n.familyHeadLabel,
                  memberId: _headMemberId,
                  onChanged: (String? value) =>
                      setState(() => _headMemberId = value),
                ),
              ],
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _isSaving ? null : _save,
              icon: const Icon(Icons.save_outlined),
              label: Text(l10n.actionSave),
            ),
          ],
        ),
      ),
    );
  }
}
