import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:man_digital/core/theme/app_motion.dart';
import 'package:man_digital/features/notifications/providers/notifications_provider.dart';
import 'package:man_digital/l10n/app_localizations.dart';

/// Cloche de l'en-tête : pastille du nombre de non-lues, petit balancement
/// à chaque nouvelle notification.
class NotificationBell extends ConsumerStatefulWidget {
  const NotificationBell({super.key});

  @override
  ConsumerState<NotificationBell> createState() => _NotificationBellState();
}

class _NotificationBellState extends ConsumerState<NotificationBell>
    with SingleTickerProviderStateMixin {
  late final AnimationController _swing = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );

  @override
  void dispose() {
    _swing.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final int unread = ref.watch(unreadNotificationsProvider);
    ref.listen<int>(unreadNotificationsProvider, (int? previous, int next) {
      if (next > (previous ?? 0) && !AppMotion.reduced(context)) {
        _swing.forward(from: 0);
      }
    });
    return IconButton(
      tooltip: l10n.notificationsOpen,
      onPressed: () async {
        await context.push('/notifications');
        if (!mounted) return;
        // Retour du centre : tout ce qui a été vu est marqué comme lu.
        ref.read(notificationsProvider.notifier).markAllRead();
      },
      icon: AnimatedBuilder(
        animation: _swing,
        builder: (BuildContext context, Widget? child) {
          final double t = _swing.value;
          // Oscillation amortie autour de l'attache de la cloche.
          final double angle = 0.35 * math.sin(t * math.pi * 6) * (1 - t);
          return Transform.rotate(
            angle: angle,
            alignment: Alignment.topCenter,
            child: child,
          );
        },
        child: Badge(
          isLabelVisible: unread > 0,
          label: Text(unread > 9 ? '9+' : '$unread'),
          child: Icon(
            unread > 0
                ? Icons.notifications_active_outlined
                : Icons.notifications_none,
          ),
        ),
      ),
    );
  }
}
