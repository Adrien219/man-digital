import 'package:flutter/material.dart';
import 'package:man_digital/core/theme/app_colors.dart';
import 'package:man_digital/core/theme/app_motion.dart';
import 'package:man_digital/core/theme/app_theme.dart';

/// Reflet doré qui balaie ses enfants : remplace les roues de chargement
/// par la silhouette du contenu attendu, ce qui rend l'attente plus courte.
class Shimmer extends StatefulWidget {
  const Shimmer({super.key, required this.child});

  final Widget child;

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (BuildContext context, Widget? child) {
        final double t = _controller.value * 2 - 0.5;
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (Rect bounds) => LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: <Color>[
              AppColors.surfaceHigh,
              AppColors.goldContainer.withValues(alpha: 0.9),
              AppColors.surfaceHigh,
            ],
            stops: <double>[
              t - 0.3,
              t,
              t + 0.3,
            ].map((double s) => s.clamp(0.0, 1.0)).toList(),
          ).createShader(bounds),
          child: child,
        );
      },
    );
  }
}

/// Bloc gris arrondi : une ligne de texte, un avatar ou une carte à venir.
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({
    super.key,
    this.width,
    this.height = 14,
    this.radius = 8,
    this.circle = false,
  });

  final double? width;
  final double height;
  final double radius;
  final bool circle;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: circle ? height : width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.surfaceHigh,
        shape: circle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: circle ? null : BorderRadius.circular(radius),
      ),
    );
  }
}

/// Liste fantôme : affichée pendant le premier chargement d'une liste.
class SkeletonList extends StatelessWidget {
  const SkeletonList({super.key, this.itemCount = 6, this.withHeader = false});

  final int itemCount;

  /// Ajoute un bloc de synthèse (totaux, statistiques) en tête de liste.
  final bool withHeader;

  @override
  Widget build(BuildContext context) {
    return Shimmer(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: <Widget>[
          if (withHeader) ...<Widget>[
            const SkeletonBox(height: 120, radius: AppTheme.radiusLarge),
            const SizedBox(height: 20),
          ],
          for (int i = 0; i < itemCount; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: Row(
                children: <Widget>[
                  const SkeletonBox(height: 44, circle: true),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        FractionallySizedBox(
                          widthFactor: i.isEven ? 0.7 : 0.55,
                          child: const SkeletonBox(),
                        ),
                        const SizedBox(height: 8),
                        FractionallySizedBox(
                          widthFactor: i.isEven ? 0.4 : 0.5,
                          child: const SkeletonBox(height: 10),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Chargement d'une fiche : anneau doré qui pulse autour de l'emblème.
class GoldLoader extends StatefulWidget {
  const GoldLoader({super.key, this.size = 56});

  final double size;

  @override
  State<GoldLoader> createState() => _GoldLoaderState();
}

class _GoldLoaderState extends State<GoldLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      _controller.value = 0.5;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: widget.size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (BuildContext context, Widget? child) {
          return CustomPaint(painter: _ArcPainter(_controller.value));
        },
      ),
    );
  }
}

class _ArcPainter extends CustomPainter {
  _ArcPainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect rect = Offset.zero & size;
    final Paint track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = AppColors.gold.withValues(alpha: 0.12);
    canvas.drawCircle(rect.center, size.width / 2 - 2, track);
    final Paint arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        colors: <Color>[
          AppColors.gold.withValues(alpha: 0),
          AppColors.goldLight,
        ],
        transform: GradientRotation(t * 6.2832),
      ).createShader(rect);
    canvas.drawArc(rect.deflate(2), t * 6.2832, 4.2, false, arc);
    final Paint dot = Paint()
      ..color = AppColors.gold.withValues(
        alpha: 0.35 + 0.4 * (1 - (t * 2 - 1).abs()),
      );
    canvas.drawCircle(rect.center, size.width * 0.12, dot);
  }

  @override
  bool shouldRepaint(_ArcPainter oldDelegate) => oldDelegate.t != t;
}
