import 'package:flutter/material.dart';
import 'package:man_digital/core/theme/app_colors.dart';
import 'package:man_digital/core/theme/app_motion.dart';
import 'package:man_digital/l10n/app_localizations.dart';

/// Écran d'ouverture animé : l'emblème apparaît dans un halo doré, puis
/// l'application se dévoile en fondu. Pendant ce temps la session est restaurée,
/// ce qui évite l'éclair d'un écran « non connecté ».
const String _logo = 'assets/images/logo_app_icon.png';

class SplashGate extends StatefulWidget {
  const SplashGate({super.key, required this.child});

  final Widget child;

  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );
  bool _done = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_done || _controller.isAnimating) return;
    if (AppMotion.reduced(context)) {
      _done = true;
      return;
    }
    precacheImage(const AssetImage(_logo), context);
    _controller.forward().whenComplete(() {
      if (mounted) setState(() => _done = true);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: <Widget>[
        widget.child,
        if (!_done)
          AnimatedBuilder(
            animation: _controller,
            builder: (BuildContext context, Widget? _) =>
                _SplashView(t: _controller.value),
          ),
      ],
    );
  }
}

class _SplashView extends StatelessWidget {
  const _SplashView({required this.t});

  final double t;

  double _range(double start, double end, Curve curve) =>
      curve.transform(((t - start) / (end - start)).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) {
    final AppLocalizations? l10n = AppLocalizations.of(context);
    final TextTheme text = Theme.of(context).textTheme;
    final double logo = _range(0, 0.45, AppMotion.emphasized);
    final double title = _range(0.25, 0.6, AppMotion.emphasized);
    final double exit = _range(0.82, 1, Curves.easeInCubic);
    return IgnorePointer(
      ignoring: exit > 0.5,
      child: Opacity(
        opacity: 1 - exit,
        child: ColoredBox(
          color: AppColors.black,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Transform.scale(
                  scale: 0.7 + 0.3 * logo + 0.08 * exit,
                  child: Opacity(
                    opacity: logo,
                    child: Container(
                      width: 112,
                      height: 112,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(34),
                        border: Border.all(
                          color: AppColors.gold.withValues(alpha: 0.5),
                        ),
                        boxShadow: <BoxShadow>[
                          BoxShadow(
                            color: AppColors.gold.withValues(
                              alpha: 0.35 * logo,
                            ),
                            blurRadius: 60,
                            spreadRadius: 4,
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(34),
                        child: Image.asset(
                          _logo,
                          fit: BoxFit.cover,
                          // L'emblème apparaît en fondu dès qu'il est chargé.
                          frameBuilder:
                              (
                                BuildContext context,
                                Widget image,
                                int? frame,
                                bool sync,
                              ) => AnimatedOpacity(
                                opacity: sync || frame != null ? 1 : 0,
                                duration: AppMotion.medium,
                                child: image,
                              ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 26),
                if (l10n != null)
                  Opacity(
                    opacity: title,
                    child: Transform.translate(
                      offset: Offset(0, 12 * (1 - title)),
                      child: Column(
                        children: <Widget>[
                          Text(
                            l10n.appShortName,
                            style: text.headlineMedium?.copyWith(
                              color: AppColors.goldLight,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            l10n.homeMotto.toUpperCase(),
                            style: text.labelSmall?.copyWith(
                              color: AppColors.gold.withValues(alpha: 0.75),
                              letterSpacing: 3,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
