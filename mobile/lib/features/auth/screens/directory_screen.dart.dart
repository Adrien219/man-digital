import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:man_digital/features/members/providers/members_provider.dart';
import 'package:man_digital/l10n/app_localizations.dart';

class DirectoryScreen extends ConsumerWidget {
  const DirectoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final canView = ref.watch(canCurrentUserViewDirectoryProvider);
    final membersAsync = ref.watch(membersListProvider);
    final pendingCountAsync = ref.watch(pendingSyncCountProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.directoryTitle),
        actions: [
          pendingCountAsync.when(
            data: (count) => count > 0
                ? Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: Chip(label: Text('${l10n.pendingSyncBadge} ($count)')),
                  )
                : const SizedBox.shrink(),
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),
        ],
      ),
      floatingActionButton: canView
          ? FloatingActionButton(
              onPressed: () => context.push('/members/new'),
              child: const Icon(Icons.person_add),
            )
          : null,
      body: !canView
          ? Center(child: Text(l10n.roleAccessDenied))
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: TextField(
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search),
                      hintText: l10n.memberSearchHint,
                    ),
                    onChanged: (value) =>
                        ref.read(memberSearchQueryProvider.notifier).state = value,
                  ),
                ),
                Expanded(
                  child: membersAsync.when(
                    data: (members) {
                      if (members.isEmpty) {
                        return Center(child: Text(l10n.memberEmptyList));
                      }
                      return ListView.separated(
                        itemCount: members.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final member = members[index];
                          return ListTile(
                            leading: CircleAvatar(
                              child: Text(
                                member.firstName.isNotEmpty
                                    ? member.firstName[0].toUpperCase()
                                    : '?',
                              ),
                            ),
                            title: Text(member.fullName),
                            subtitle: Text(member.phoneNumber ?? member.status.value),
                            onTap: () => context.push('/members/${member.id}'),
                          );
                        },
                      );
                    },
                    loading: () => const Center(child: CircularProgressIndicator()),
                    error: (err, _) => Center(child: Text(err.toString())),
                  ),
                ),
              ],
            ),
    );
  }
}