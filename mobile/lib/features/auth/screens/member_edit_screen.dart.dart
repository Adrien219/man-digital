import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:man_digital/features/members/models/member_model.dart';
import 'package:man_digital/features/members/providers/members_provider.dart';
import 'package:man_digital/l10n/app_localizations.dart';

class MemberEditScreen extends ConsumerStatefulWidget {
  const MemberEditScreen({super.key, this.memberId});

  final String? memberId;

  @override
  ConsumerState<MemberEditScreen> createState() => _MemberEditScreenState();
}

class _MemberEditScreenState extends ConsumerState<MemberEditScreen> {
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  MemberStatus _status = MemberStatus.visiteur;
  bool _initialized = false;

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _save(AppLocalizations l10n) async {
    final isNew = widget.memberId == null;
    final id = widget.memberId ?? 'local-${DateTime.now().millisecondsSinceEpoch}';
    final member = MemberModel(
      id: id,
      firstName: _firstNameController.text.trim(),
      lastName: _lastNameController.text.trim(),
      phoneNumber: _phoneController.text.trim().isEmpty
          ? null
          : _phoneController.text.trim(),
      email: _emailController.text.trim().isEmpty
          ? null
          : _emailController.text.trim(),
      status: _status,
    );

    await ref.read(memberRepositoryProvider).saveMemberOffline(member, isNew: isNew);
    ref.invalidate(membersListProvider);
    ref.invalidate(pendingSyncCountProvider);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.offlineQueuedNotice)),
    );
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isNew = widget.memberId == null;

    if (!isNew && !_initialized) {
      final members = ref.watch(membersListProvider).valueOrNull ?? [];
      final existing = members.where((m) => m.id == widget.memberId).firstOrNull;
      if (existing != null) {
        _firstNameController.text = existing.firstName;
        _lastNameController.text = existing.lastName;
        _phoneController.text = existing.phoneNumber ?? '';
        _emailController.text = existing.email ?? '';
        _status = existing.status;
        _initialized = true;
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(isNew ? l10n.memberCreateTitle : l10n.memberEditTitle),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          TextField(
            controller: _firstNameController,
            decoration: InputDecoration(labelText: l10n.memberFirstNameLabel),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _lastNameController,
            decoration: InputDecoration(labelText: l10n.memberLastNameLabel),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(labelText: l10n.authPhoneLabel),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            decoration: InputDecoration(labelText: l10n.memberEmailLabel),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<MemberStatus>(
            value: _status,
            decoration: InputDecoration(labelText: l10n.memberStatusLabel),
            items: [
              DropdownMenuItem(
                value: MemberStatus.membreBaptise,
                child: Text(l10n.memberStatusBaptise),
              ),
              DropdownMenuItem(
                value: MemberStatus.converti,
                child: Text(l10n.memberStatusConverti),
              ),
              DropdownMenuItem(
                value: MemberStatus.visiteur,
                child: Text(l10n.memberStatusVisiteur),
              ),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _status = value);
            },
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () => _save(l10n),
            child: Text(l10n.memberSaveButton),
          ),
        ],
      ),
    );
  }
}