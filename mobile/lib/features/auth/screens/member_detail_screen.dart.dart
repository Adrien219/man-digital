import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/features/members/providers/members_provider.dart';
import 'package:man_digital/l10n/app_localizations.dart';

class MemberDetailScreen extends ConsumerWidget {
  const MemberDetailScreen({super.key, required this.memberId});

  final String memberId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final membersAsync = ref.watch(membersListProvider);
    final currentUser = ref.watch(authProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.memberDetailTitle),
        actions: [
          if (canEditMember(currentUser, memberId))
            IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () => context.push('/members/$memberId/edit'),
            ),
        ],
      ),
      body: membersAsync.when(
        data: (members) {
          final matches = members.where((m) => m.id == memberId).toList();
          if (matches.isEmpty) {
            return Center(child: Text(l10n.memberNotFound));
          }
          final member = matches.first;
          return ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Text(member.fullName, style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 12),
              if (member.phoneNumber != null) Text(member.phoneNumber!),
              if (member.email != null) Text(member.email!),
              const SizedBox(height: 8),
              Text('${l10n.memberStatusLabel} : ${member.status.value}'),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text(err.toString())),
      ),
    );
  }
}