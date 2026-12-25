import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:man_digital/core/router/app_router.dart';
import 'package:man_digital/core/theme/app_colors.dart';
import 'package:man_digital/core/theme/app_motion.dart';
import 'package:man_digital/core/theme/app_theme.dart';
import 'package:man_digital/features/notifications/models/app_notification.dart';
import 'package:man_digital/features/notifications/providers/notifications_provider.dart';
import 'package:man_digital/features/notifications/widgets/notification_content.dart';
import 'package:man_digital/l10n/app_localizations.dart';

/// Bandeau qui descend du haut de l'écran à chaque nouvelle notification,
/// puis remonte seul après quelques secondes. Toucher le bandeau ouvre le centre.
class NotificationToastHost extends ConsumerStatefulWidget {
  const NotificationToastHost({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<NotificationToastHost> createState() =>
      _NotificationToastHostState();
}

class _NotificationToastHostState extends ConsumerState<NotificationToastHost>
    with SingleTickerProviderStateMixin {
  /// Entrée, maintien à l'écran puis sortie : une seule animation, sans minuteur.
  static const Duration _total = Duration(milliseconds: 4600);

  late final AnimationController _controller =
      AnimationController(vsync: this, duration: _total)
        ..addStatusListener((AnimationStatus status) {
          if (status == AnimationStatus.completed) {
            ref.read(notificationToastProvider.notifier).dismiss();
          }
        });

  late final Animation<double> _visibility =
      TweenSequence<double>(<TweenSequenceItem<double>>[
        TweenSequenceItem<double>(
          tween: Tween<double>(
            begin: 0,
            end: 1,
          ).chain(CurveTween(curve: AppMotion.emphasized)),
          weight: 8,
        ),
        TweenSequenceItem<double>(tween: ConstantTween<double>(1), weight: 84),
        TweenSequenceItem<double>(
          tween: Tween<double>(
            begin: 1,
            end: 0,
          ).chain(CurveTween(curve: Curves.easeInCubic)),
          weight: 8,
        ),
      ]).animate(_controller);

  AppNotification? _shown;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _close() {
    if (_controller.isAnimating && _controller.value < 0.92) {
      _controller.animateTo(1, duration: AppMotion.medium);
    }
  }

  void _open() {
    final String? route = _shown?.route;
    _close();
    ref.read(appRouterProvider).push(route ?? '/notifications');
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AppNotification?>(notificationToastProvider, (
      _,
      AppNotification? next,
    ) {
      if (next == null) return;
      setState(() => _shown = next);
      _controller.forward(from: 0);
    });
    final AppNotification? shown = _shown;
    return Stack(
      children: <Widget>[
        widget.child,
        if (shown != null)
          AnimatedBuilder(
            animation: _visibility,
            builder: (BuildContext context, Widget? child) {
              final double v = _visibility.value;
              if (v == 0) return const SizedBox.shrink();
              return Positioned(
                left: 12,
                right: 12,
                top: MediaQuery.paddingOf(context).top + 8 - 24 * (1 - v),
                child: Opacity(opacity: v, child: child),
              );
            },
            child: _ToastCard(
              notification: shown,
              onTap: _open,
              onClose: _close,
            ),
          ),
      ],
    );
  }
}

class _ToastCard extends StatelessWidget {
  const _ToastCard({
    required this.notification,
    required this.onTap,
    required this.onClose,
  });

  final AppNotification notification;
  final VoidCallback onTap;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final NotificationContent content = NotificationContent.of(
      context,
      notification,
    );
    final TextTheme text = Theme.of(context).textTheme;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Material(
          color: Colors.transparent,
          child: Dismissible(
            key: ValueKey<String>(notification.id),
            direction: DismissDirection.up,
            onDismissed: (_) => onClose(),
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: AppColors.glassGradient,
                borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
                border: Border.all(
                  color: content.color.withValues(alpha: 0.45),
                ),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.5),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
                  child: Row(
                    children: <Widget>[
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: content.color.withValues(alpha: 0.16),
                        ),
                        child: Icon(
                          content.icon,
                          color: content.color,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Text(content.title, style: text.titleSmall),
                            const SizedBox(height: 2),
                            Text(
                              content.body,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: text.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      // Pas d'infobulle : le bandeau est au-dessus du navigateur.
                      Semantics(
                        button: true,
                        label: AppLocalizations.of(
                          context,
                        )!.notificationsDismiss,
                        child: InkResponse(
                          onTap: onClose,
                          radius: 20,
                          child: const Padding(
                            padding: EdgeInsets.all(10),
                            child: Icon(
                              Icons.close,
                              size: 18,
                              color: AppColors.muted,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
