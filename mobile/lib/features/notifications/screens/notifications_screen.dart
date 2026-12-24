import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:man_digital/core/theme/app_colors.dart';
import 'package:man_digital/core/theme/app_motion.dart';
import 'package:man_digital/features/notifications/models/app_notification.dart';
import 'package:man_digital/features/notifications/providers/notifications_provider.dart';
import 'package:man_digital/features/notifications/widgets/notification_content.dart';
import 'package:man_digital/l10n/app_localizations.dart';

/// Centre de notifications : non lues en relief, glisser pour effacer.
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final List<AppNotification> items = ref.watch(notificationsProvider);
    final NotificationsNotifier notifier = ref.read(
      notificationsProvider.notifier,
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.notificationsTitle),
        actions: <Widget>[
          if (items.isNotEmpty)
            PopupMenuButton<String>(
              onSelected: (String action) =>
                  action == 'read' ? notifier.markAllRead() : notifier.clear(),
              itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                PopupMenuItem<String>(
                  value: 'read',
                  child: Text(l10n.notificationsMarkAllRead),
                ),
                PopupMenuItem<String>(
                  value: 'clear',
                  child: Text(l10n.notificationsClear),
                ),
              ],
            ),
        ],
      ),
      body: items.isEmpty
          ? Center(
              child: FadeSlideIn(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Container(
                      width: 96,
                      height: 96,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: AppColors.glassGradient,
                        border: Border.all(
                          color: AppColors.gold.withValues(alpha: 0.3),
                        ),
                      ),
                      child: const Icon(
                        Icons.notifications_none,
                        size: 40,
                        color: AppColors.goldLight,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      l10n.notificationsEmpty,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (BuildContext context, int index) {
                final AppNotification item = items[index];
                return FadeSlideIn(
                  delay: FadeSlideIn.stagger(index.clamp(0, 8)),
                  child: Dismissible(
                    key: ValueKey<String>(item.id),
                    onDismissed: (_) => notifier.remove(item.id),
                    child: _NotificationTile(notification: item),
                  ),
                );
              },
            ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.notification});

  final AppNotification notification;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final NotificationContent content = NotificationContent.of(
      context,
      notification,
    );
    final TextTheme text = Theme.of(context).textTheme;
    final String? route = notification.route;
    return Card(
      clipBehavior: Clip.antiAlias,
      color: notification.read ? AppColors.surfaceLow : AppColors.surfaceMid,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: notification.read
              ? Colors.white.withValues(alpha: 0.05)
              : content.color.withValues(alpha: 0.35),
        ),
      ),
      child: InkWell(
        onTap: route == null ? null : () => context.push(route),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: content.color.withValues(alpha: 0.15),
                ),
                child: Icon(content.icon, color: content.color, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(content.title, style: text.titleSmall),
                        ),
                        Text(
                          relativeTime(l10n, notification.createdAt),
                          style: text.bodySmall,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      content.body,
                      style: text.bodyMedium?.copyWith(color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              if (!notification.read)
                Container(
                  margin: const EdgeInsets.only(left: 8, top: 4),
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: AppColors.gold,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
