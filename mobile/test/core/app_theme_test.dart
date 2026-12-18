import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:man_digital/core/theme/app_colors.dart';
import 'package:man_digital/core/theme/app_theme.dart';

void main() {
  test('le thème est sombre, avec le doré comme couleur principale', () {
    final ThemeData theme = AppTheme.dark();
    expect(theme.brightness, Brightness.dark);
    expect(theme.colorScheme.primary, AppColors.gold);
    expect(theme.scaffoldBackgroundColor, AppColors.black);
  });

  test('la palette des états est disponible dans le thème', () {
    final AppPalette? palette = AppTheme.dark().extension<AppPalette>();
    expect(palette, isNotNull);
    expect(palette!.success, AppColors.emerald);
    expect(palette.danger, AppColors.ruby);
  });

  test("l'interpolation de la palette reste cohérente", () {
    const AppPalette other = AppPalette(
      success: Colors.black,
      info: Colors.black,
      warning: Colors.black,
      danger: Colors.black,
    );
    expect(AppPalette.dark.lerp(other, 0).success, AppColors.emerald);
    expect(AppPalette.dark.lerp(other, 1).success, Colors.black);
  });
}
