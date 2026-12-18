import 'package:flutter/material.dart';
import 'package:man_digital/core/theme/app_colors.dart';
import 'package:man_digital/core/theme/app_motion.dart';
import 'package:man_digital/core/theme/app_theme.dart';

/// Carte mise en avant : fond « verre fumé » et liseré doré.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius = BorderRadius.circular(AppTheme.radiusLarge);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: AppColors.glassGradient,
        borderRadius: radius,
        border: Border.all(color: AppColors.gold.withValues(alpha: 0.28)),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.gold.withValues(alpha: 0.08),
            blurRadius: 28,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Pastille ronde teintée qui porte une icône.
class IconBadge extends StatelessWidget {
  const IconBadge({
    super.key,
    required this.icon,
    this.color = AppColors.gold,
    this.size = 44,
  });

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.14),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Icon(icon, color: color, size: size * 0.5),
    );
  }
}

/// Titre de section : petite barre dorée suivie du libellé.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: <Widget>[
          Container(
            width: 4,
            height: 18,
            decoration: BoxDecoration(
              gradient: AppColors.goldGradient,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 10),
          Text(label, style: Theme.of(context).textTheme.titleMedium),
        ],
      ),
    );
  }
}

/// Tuile d'accès rapide : icône dorée, libellé, chevron.
class ActionTile extends StatelessWidget {
  const ActionTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.color = AppColors.gold,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      child: Card(
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                IconBadge(icon: icon, color: color),
                const SizedBox(height: 14),
                Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Bouton principal en dégradé doré, pour l'action phare d'un écran.
class GoldGradientButton extends StatelessWidget {
  const GoldGradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onPressed != null;
    return Opacity(
      opacity: enabled ? 1 : 0.5,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: AppColors.goldGradient,
          borderRadius: BorderRadius.circular(40),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: AppColors.gold.withValues(alpha: 0.18),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: FilledButton(
          onPressed: onPressed,
          style: FilledButton.styleFrom(
            backgroundColor: Colors.transparent,
            disabledBackgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
              if (icon != null) ...<Widget>[
                const SizedBox(width: 10),
                Icon(icon, size: 20),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Fond d'écran décoratif : halos dorés qui dérivent lentement et fines
/// formes géométriques (arcs, constellation), sur noir profond.
/// L'animation s'arrête si l'utilisateur a demandé moins d'animations.
class GoldHaloBackground extends StatefulWidget {
  const GoldHaloBackground({super.key, required this.child});

  final Widget child;

  @override
  State<GoldHaloBackground> createState() => _GoldHaloBackgroundState();
}

class _GoldHaloBackgroundState extends State<GoldHaloBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 18),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.black,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          RepaintBoundary(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (BuildContext context, Widget? child) => CustomPaint(
                painter: _AmbientPainter(
                  Curves.easeInOutSine.transform(_controller.value),
                ),
              ),
            ),
          ),
          widget.child,
        ],
      ),
    );
  }
}

class _AmbientPainter extends CustomPainter {
  _AmbientPainter(this.t);

  final double t;

  void _orb(Canvas canvas, Offset center, double radius, Color color) {
    final Rect rect = Rect.fromCircle(center: center, radius: radius);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: <Color>[color, color.withValues(alpha: 0)],
        ).createShader(rect),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    // Halos : un or chaud en haut à droite, un or profond plus bas à gauche.
    _orb(
      canvas,
      Offset(w * (0.85 - 0.12 * t), h * (0.02 + 0.06 * t)),
      w * 0.9,
      AppColors.gold.withValues(alpha: 0.13),
    );
    _orb(
      canvas,
      Offset(w * (0.05 + 0.15 * t), h * (0.62 - 0.08 * t)),
      w * 0.7,
      AppColors.goldDeep.withValues(alpha: 0.10),
    );
    _orb(
      canvas,
      Offset(w * (0.7 - 0.1 * t), h * 1.02),
      w * 0.6,
      AppColors.sapphire.withValues(alpha: 0.05),
    );

    // Arcs concentriques fins, comme les rayons d'un chandelier.
    final Paint line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = AppColors.gold.withValues(alpha: 0.07);
    final Offset arcCenter = Offset(w * 1.05, -h * 0.02);
    for (int i = 1; i <= 4; i++) {
      final double r = w * (0.28 + 0.16 * i) + 8 * t;
      canvas.drawArc(
        Rect.fromCircle(center: arcCenter, radius: r),
        1.6,
        1.5,
        false,
        line,
      );
    }

    // Petite constellation de points dorés qui scintillent.
    const List<Offset> stars = <Offset>[
      Offset(0.12, 0.10),
      Offset(0.30, 0.18),
      Offset(0.62, 0.08),
      Offset(0.88, 0.30),
      Offset(0.20, 0.42),
      Offset(0.78, 0.55),
      Offset(0.40, 0.72),
      Offset(0.90, 0.86),
      Offset(0.08, 0.90),
    ];
    for (int i = 0; i < stars.length; i++) {
      final double phase = (t + i * 0.13) % 1;
      final double alpha = 0.10 + 0.25 * (1 - (phase * 2 - 1).abs());
      canvas.drawCircle(
        Offset(stars[i].dx * w, stars[i].dy * h),
        i.isEven ? 1.4 : 1.0,
        Paint()..color = AppColors.goldLight.withValues(alpha: alpha),
      );
    }
  }

  @override
  bool shouldRepaint(_AmbientPainter oldDelegate) => oldDelegate.t != t;
}
