import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:man_digital/features/members/models/member_model.dart';
import 'package:man_digital/features/members/providers/members_provider.dart';
import 'package:man_digital/l10n/app_localizations.dart';

/// Choix d'un membre dans une liste avec recherche.
Future<MemberModel?> pickMember(
  BuildContext context, {
  Set<String> exclude = const <String>{},
}) {
  return showModalBottomSheet<MemberModel>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => FractionallySizedBox(
      heightFactor: 0.85,
      child: _MemberPickerSheet(exclude: exclude),
    ),
  );
}

class _MemberPickerSheet extends ConsumerStatefulWidget {
  const _MemberPickerSheet({required this.exclude});

  final Set<String> exclude;

  @override
  ConsumerState<_MemberPickerSheet> createState() => _MemberPickerSheetState();
}

class _MemberPickerSheetState extends ConsumerState<_MemberPickerSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final String query = _query.trim().toLowerCase();
    final List<MemberModel> members = <MemberModel>[
      for (final MemberModel member
          in ref.watch(allMembersProvider).value ?? const <MemberModel>[])
        if (!widget.exclude.contains(member.id) &&
            (member.fullName.toLowerCase().contains(query) ||
                (member.phoneNumber ?? '').contains(query)))
          member,
    ];
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              autofocus: true,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: l10n.memberSearchHint,
              ),
              onChanged: (String value) => setState(() => _query = value),
            ),
          ),
          Expanded(
            child: members.isEmpty
                ? Center(child: Text(l10n.memberEmptyList))
                : ListView.builder(
                    itemCount: members.length,
                    itemBuilder: (BuildContext context, int index) {
                      final MemberModel member = members[index];
                      return ListTile(
                        leading: const Icon(Icons.person_outline),
                        title: Text(member.fullName),
                        subtitle: member.phoneNumber == null
                            ? null
                            : Text(member.phoneNumber!),
                        onTap: () => Navigator.of(context).pop(member),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

/// Champ de formulaire désignant un membre par son nom.
class MemberField extends ConsumerWidget {
  const MemberField({
    super.key,
    required this.label,
    required this.memberId,
    required this.onChanged,
    this.enabled = true,
    this.helperText,
  });

  final String label;
  final String? memberId;
  final ValueChanged<String?> onChanged;
  final bool enabled;
  final String? helperText;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final String? id = memberId;
    final String? name =
        id == null ? null : ref.watch(memberNameProvider(id)) ?? l10n.memberNotFound;
    return InkWell(
      onTap: !enabled
          ? null
          : () async {
              final MemberModel? picked = await pickMember(context);
              if (picked != null) onChanged(picked.id);
            },
      child: InputDecorator(
        isEmpty: name == null,
        decoration: InputDecoration(
          enabled: enabled,
          labelText: label,
          helperText: helperText,
          suffixIcon: name != null && enabled
              ? IconButton(
                  tooltip: l10n.actionClear,
                  icon: const Icon(Icons.clear),
                  onPressed: () => onChanged(null),
                )
              : const Icon(Icons.person_search_outlined),
        ),
        child: name == null ? null : Text(name),
      ),
    );
  }
}

/// Nom d'un membre actif, `null` s'il est inconnu ou supprimé.
final memberNameProvider = Provider.family<String?, String>((ref, id) {
  final List<MemberModel>? members = ref.watch(allMembersProvider).value;
  return members?.where((MemberModel m) => m.id == id).firstOrNull?.fullName;
});
