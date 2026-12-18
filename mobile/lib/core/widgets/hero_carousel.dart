import 'dart:async';

import 'package:flutter/material.dart';
import 'package:man_digital/core/theme/app_colors.dart';
import 'package:man_digital/core/theme/app_motion.dart';
import 'package:man_digital/core/theme/app_theme.dart';

/// Une diapositive du carrousel de l'accueil.
class HeroSlide {
  const HeroSlide({
    required this.icon,
    required this.title,
    required this.body,
    required this.accent,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String body;

  /// Teinte de la diapositive (or, saphir, émeraude...).
  final Color accent;
  final String? actionLabel;
  final VoidCallback? onAction;
}

/// Carrousel à défilement automatique : les cartes voisines dépassent
/// légèrement et rapetissent, des points indiquent la position.
/// Le défilement automatique se met en pause quand l'utilisateur fait glisser
/// et s'arrête si les animations sont réduites.
class HeroCarousel extends StatefulWidget {
  const HeroCarousel({
    super.key,
    required this.slides,
    this.height = 224,
    this.interval = const Duration(seconds: 6),
  });

  final List<HeroSlide> slides;
  final double height;
  final Duration interval;

  @override
  State<HeroCarousel> createState() => _HeroCarouselState();
}

class _HeroCarouselState extends State<HeroCarousel> {
  final PageController _controller = PageController(viewportFraction: 0.9);
  Timer? _timer;
  int _page = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _restartAutoplay();
  }

  void _restartAutoplay() {
    _timer?.cancel();
    _timer = null;
    if (AppMotion.reduced(context) || widget.slides.length < 2) return;
    _timer = Timer.periodic(widget.interval, (_) {
      if (!mounted || !_controller.hasClients) return;
      final int next = (_page + 1) % widget.slides.length;
      _controller.animateToPage(
        next,
        duration: AppMotion.slow,
        curve: AppMotion.emphasized,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        SizedBox(
          height: widget.height,
          child: NotificationListener<ScrollStartNotification>(
            onNotification: (ScrollStartNotification n) {
              if (n.dragDetails != null) _restartAutoplay();
              return false;
            },
            child: PageView.builder(
              controller: _controller,
              padEnds: false,
              itemCount: widget.slides.length,
              onPageChanged: (int page) => setState(() => _page = page),
              itemBuilder: (BuildContext context, int index) {
                return AnimatedBuilder(
                  animation: _controller,
                  builder: (BuildContext context, Widget? child) {
                    double delta = 0;
                    if (_controller.hasClients &&
                        _controller.position.haveDimensions) {
                      delta = (_controller.page! - index).abs().clamp(0.0, 1.0);
                    } else {
                      delta = index == _page ? 0 : 1;
                    }
                    return Transform.scale(
                      scale: 1 - 0.06 * delta,
                      child: Opacity(opacity: 1 - 0.35 * delta, child: child),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: _SlideCard(slide: widget.slides[index]),
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 12),
        _Dots(count: widget.slides.length, active: _page),
      ],
    );
  }
}

class _SlideCard extends StatelessWidget {
  const _SlideCard({required this.slide});

  final HeroSlide slide;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final BorderRadius radius = BorderRadius.circular(AppTheme.radiusLarge + 4);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            Color.alphaBlend(
              slide.accent.withValues(alpha: 0.22),
              AppColors.surfaceMid,
            ),
            AppColors.surfaceLow,
          ],
        ),
        border: Border.all(color: slide.accent.withValues(alpha: 0.35)),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: slide.accent.withValues(alpha: 0.12),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          children: <Widget>[
            // Formes décoratives : cercles concentriques et grande icône en filigrane.
            Positioned(
              right: -40,
              top: -40,
              child: _Rings(color: slide.accent),
            ),
            Positioned(
              right: 18,
              bottom: 14,
              child: Icon(
                slide.icon,
                size: 92,
                color: slide.accent.withValues(alpha: 0.13),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: slide.accent.withValues(alpha: 0.18),
                      border: Border.all(
                        color: slide.accent.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Icon(slide.icon, size: 20, color: slide.accent),
                  ),
                  const SizedBox(height: 12),
                  Text(slide.title, style: text.headlineSmall),
                  const SizedBox(height: 6),
                  Text(
                    slide.body,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodyMedium?.copyWith(
                      color: AppColors.ivory.withValues(alpha: 0.8),
                    ),
                  ),
                  const Spacer(),
                  if (slide.actionLabel != null)
                    InkWell(
                      onTap: slide.onAction,
                      borderRadius: BorderRadius.circular(30),
                      child: Ink(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(30),
                          color: slide.accent.withValues(alpha: 0.18),
                          border: Border.all(
                            color: slide.accent.withValues(alpha: 0.5),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Text(
                              slide.actionLabel!,
                              style: text.labelLarge?.copyWith(
                                color: AppColors.ivory,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Icon(
                              Icons.arrow_forward_rounded,
                              size: 16,
                              color: slide.accent,
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Rings extends StatelessWidget {
  const _Rings({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 170,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          for (final double size in <double>[170, 120, 70])
            Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: color.withValues(alpha: 0.12)),
              ),
            ),
        ],
      ),
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.active});

  final int count;
  final int active;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        for (int i = 0; i < count; i++)
          AnimatedContainer(
            duration: AppMotion.medium,
            curve: AppMotion.emphasized,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: i == active ? 22 : 7,
            height: 7,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              gradient: i == active ? AppColors.goldGradient : null,
              color: i == active ? null : AppColors.outline,
            ),
          ),
      ],
    );
  }
}
