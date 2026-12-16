import 'package:flutter/material.dart';

/// Charte graphique du C.E.D.C Le Chandelier : noir profond et or, avec quatre teintes
/// complémentaires réservées aux états (succès, information, alerte, erreur).
class AppColors {
  AppColors._();

  // Noirs (du plus profond au plus clair).
  static const Color black = Color(0xFF0A0A0C);
  static const Color surface = Color(0xFF111114);
  static const Color surfaceLow = Color(0xFF15151A);
  static const Color surfaceMid = Color(0xFF1B1B21);
  static const Color surfaceHigh = Color(0xFF22222A);
  static const Color surfaceHighest = Color(0xFF2A2A33);

  // Ors mats et chauds (référence : logo de l'église, doré peu saturé).
  static const Color gold = Color(0xFFBFA05A);
  static const Color goldLight = Color(0xFFD9C28A);
  static const Color goldDeep = Color(0xFF8F7638);
  static const Color goldContainer = Color(0xFF2E2614);
  static const Color onGold = Color(0xFF17130A);

  // Textes.
  static const Color ivory = Color(0xFFF5F0E6);
  static const Color muted = Color(0xFFA9A49A);
  static const Color outline = Color(0xFF4A4A54);
  static const Color outlineSoft = Color(0xFF2C2C35);

  // Complémentaires.
  static const Color emerald = Color(0xFF3DBE8B);
  static const Color sapphire = Color(0xFF5B8DEF);
  static const Color sapphireContainer = Color(0xFF1C2A45);
  static const Color amber = Color(0xFFF0A04B);
  static const Color ruby = Color(0xFFE5675F);
  static const Color rubyContainer = Color(0xFF4A1A18);

  /// Dégradé or utilisé pour les éléments mis en avant.
  static const LinearGradient goldGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[goldLight, gold, goldDeep],
  );

  /// Fond « verre fumé » des cartes mises en avant.
  static const LinearGradient glassGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[Color(0xFF221F18), Color(0xFF15151A)],
  );
}

/// Couleurs d'état accessibles via `Theme.of(context).extension<AppPalette>()`.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.success,
    required this.info,
    required this.warning,
    required this.danger,
  });

  final Color success;
  final Color info;
  final Color warning;
  final Color danger;

  static const AppPalette dark = AppPalette(
    success: AppColors.emerald,
    info: AppColors.sapphire,
    warning: AppColors.amber,
    danger: AppColors.ruby,
  );

  /// Palette du thème courant, avec repli sur la palette sombre.
  static AppPalette of(BuildContext context) => Theme.of(context).extension<AppPalette>() ?? dark;

  @override
  AppPalette copyWith({Color? success, Color? info, Color? warning, Color? danger}) {
    return AppPalette(
      success: success ?? this.success,
      info: info ?? this.info,
      warning: warning ?? this.warning,
      danger: danger ?? this.danger,
    );
  }

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return AppPalette(
      success: Color.lerp(success, other.success, t)!,
      info: Color.lerp(info, other.info, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
    );
  }
}
