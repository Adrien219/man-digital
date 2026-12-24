import 'package:flutter/material.dart';
import 'package:man_digital/core/theme/app_colors.dart';
import 'package:man_digital/features/auth/widgets/role_label.dart';
import 'package:man_digital/features/auth/models/user_model.dart';
import 'package:man_digital/features/notifications/models/app_notification.dart';
import 'package:man_digital/l10n/app_localizations.dart';

/// Texte, icône et couleur d'une notification, traduits au moment de l'affichage.
class NotificationContent {
  const NotificationContent({
    required this.title,
    required this.body,
    required this.icon,
    required this.color,
  });

  final String title;
  final String body;
  final IconData icon;
  final Color color;

  NotificationContent._todo(
    AppLocalizations l10n,
    AppNotification notification, {
    required this.title,
    required this.icon,
    required this.color,
  }) : body = l10n.notificationsTodoBody(
         notification.argument ?? '',
         notification.amount ?? '',
       );

  factory NotificationContent.of(
    BuildContext context,
    AppNotification notification,
  ) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final AppPalette palette = AppPalette.of(context);
    switch (notification.kind) {
      case AppNotificationKind.welcome:
        return NotificationContent(
          title: l10n.notificationsWelcomeTitle,
          body: l10n.notificationsWelcomeBody(
            roleLabel(l10n, UserRole.fromValue(notification.argument ?? '')),
          ),
          icon: Icons.waving_hand_outlined,
          color: AppColors.gold,
        );
      case AppNotificationKind.offline:
        return NotificationContent(
          title: l10n.notificationsOfflineTitle,
          body: l10n.notificationsOfflineBody,
          icon: Icons.cloud_off_outlined,
          color: palette.warning,
        );
      case AppNotificationKind.backOnline:
        return NotificationContent(
          title: l10n.notificationsBackOnlineTitle,
          body: l10n.notificationsBackOnlineBody,
          icon: Icons.cloud_done_outlined,
          color: palette.success,
        );
      case AppNotificationKind.rejected:
        return NotificationContent(
          title: l10n.notificationsRejectedTitle,
          body: l10n.notificationsRejectedBody(
            int.tryParse(notification.argument ?? '') ?? 1,
          ),
          icon: Icons.report_gmailerrorred_outlined,
          color: palette.danger,
        );
      case AppNotificationKind.expenseToApprove:
        return NotificationContent._todo(
          l10n,
          notification,
          title: l10n.notificationsExpenseToApproveTitle,
          icon: Icons.fact_check_outlined,
          color: palette.warning,
        );
      case AppNotificationKind.expenseToPay:
        return NotificationContent._todo(
          l10n,
          notification,
          title: l10n.notificationsExpenseToPayTitle,
          icon: Icons.payments_outlined,
          color: palette.warning,
        );
      case AppNotificationKind.countToRecheck:
        return NotificationContent._todo(
          l10n,
          notification,
          title: l10n.notificationsCountToRecheckTitle,
          icon: Icons.calculate_outlined,
          color: palette.warning,
        );
      case AppNotificationKind.expenseApproved:
        return NotificationContent._todo(
          l10n,
          notification,
          title: l10n.notificationsExpenseApprovedTitle,
          icon: Icons.thumb_up_alt_outlined,
          color: palette.success,
        );
      case AppNotificationKind.expenseRejected:
        return NotificationContent._todo(
          l10n,
          notification,
          title: l10n.notificationsExpenseRejectedTitle,
          icon: Icons.block_outlined,
          color: palette.danger,
        );
      case AppNotificationKind.expensePaid:
        return NotificationContent._todo(
          l10n,
          notification,
          title: l10n.notificationsExpensePaidTitle,
          icon: Icons.check_circle_outline,
          color: palette.success,
        );
    }
  }
}

/// Date relative courte : « À l'instant », « Il y a 5 min »...
String relativeTime(AppLocalizations l10n, DateTime at, {DateTime? now}) {
  final Duration age = (now ?? DateTime.now()).difference(at);
  if (age.inMinutes < 1) return l10n.notificationsJustNow;
  if (age.inHours < 1) return l10n.notificationsMinutesAgo(age.inMinutes);
  if (age.inDays < 1) return l10n.notificationsHoursAgo(age.inHours);
  return l10n.notificationsDaysAgo(age.inDays);
}
