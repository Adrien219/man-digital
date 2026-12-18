import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:man_digital/core/theme/app_colors.dart';
import 'package:man_digital/core/theme/app_motion.dart';

/// Thème unique de l'application : noir et or, cartes « verre fumé »,
/// boutons arrondis et champs de saisie doux.
class AppTheme {
  AppTheme._();

  static const String _displayFont = 'PlayfairDisplay';
  static const String _bodyFont = 'Manrope';

  static const double radiusSmall = 12;
  static const double radiusMedium = 16;
  static const double radiusLarge = 22;

  static const ColorScheme _scheme = ColorScheme(
    brightness: Brightness.dark,
    primary: AppColors.gold,
    onPrimary: AppColors.onGold,
    primaryContainer: AppColors.goldContainer,
    onPrimaryContainer: AppColors.goldLight,
    secondary: AppColors.sapphire,
    onSecondary: Color(0xFF0B1630),
    secondaryContainer: AppColors.sapphireContainer,
    onSecondaryContainer: Color(0xFFD5E2FF),
    tertiary: AppColors.emerald,
    onTertiary: Color(0xFF06261A),
    tertiaryContainer: Color(0xFF103A2B),
    onTertiaryContainer: Color(0xFFBDF2DA),
    error: AppColors.ruby,
    onError: Color(0xFF2B0907),
    errorContainer: AppColors.rubyContainer,
    onErrorContainer: Color(0xFFFFD9D5),
    surface: AppColors.surface,
    onSurface: AppColors.ivory,
    onSurfaceVariant: AppColors.muted,
    surfaceDim: AppColors.black,
    surfaceBright: AppColors.surfaceHighest,
    surfaceContainerLowest: AppColors.black,
    surfaceContainerLow: AppColors.surfaceLow,
    surfaceContainer: AppColors.surfaceMid,
    surfaceContainerHigh: AppColors.surfaceHigh,
    surfaceContainerHighest: AppColors.surfaceHighest,
    outline: AppColors.outline,
    outlineVariant: AppColors.outlineSoft,
    shadow: Colors.black,
    scrim: Colors.black,
    inverseSurface: AppColors.ivory,
    onInverseSurface: AppColors.black,
    inversePrimary: AppColors.goldDeep,
    surfaceTint: Colors.transparent,
  );

  static TextTheme _textTheme() {
    const TextStyle display = TextStyle(
      fontFamily: _displayFont,
      color: AppColors.ivory,
      fontWeight: FontWeight.w700,
    );
    const TextStyle body = TextStyle(
      fontFamily: _bodyFont,
      color: AppColors.ivory,
    );
    return TextTheme(
      displayLarge: display.copyWith(
        fontSize: 52,
        height: 1.08,
        letterSpacing: -0.5,
      ),
      displayMedium: display.copyWith(
        fontSize: 42,
        height: 1.1,
        letterSpacing: -0.4,
      ),
      displaySmall: display.copyWith(
        fontSize: 34,
        height: 1.12,
        letterSpacing: -0.3,
      ),
      headlineLarge: display.copyWith(
        fontSize: 30,
        height: 1.18,
        letterSpacing: -0.2,
      ),
      headlineMedium: display.copyWith(
        fontSize: 26,
        height: 1.2,
        letterSpacing: -0.1,
      ),
      headlineSmall: display.copyWith(fontSize: 22, height: 1.25),
      titleLarge: display.copyWith(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        height: 1.3,
      ),
      titleMedium: body.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        height: 1.35,
        letterSpacing: 0.1,
      ),
      titleSmall: body.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        height: 1.35,
        letterSpacing: 0.1,
      ),
      bodyLarge: body.copyWith(
        fontSize: 16,
        height: 1.5,
        fontWeight: FontWeight.w500,
      ),
      bodyMedium: body.copyWith(
        fontSize: 14,
        height: 1.5,
        fontWeight: FontWeight.w500,
      ),
      bodySmall: body.copyWith(
        fontSize: 12.5,
        height: 1.45,
        fontWeight: FontWeight.w500,
        color: AppColors.muted,
      ),
      labelLarge: body.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.3,
      ),
      labelMedium: body.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.3,
      ),
      labelSmall: body.copyWith(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.5,
      ),
    );
  }

  static ThemeData dark() {
    const ColorScheme scheme = _scheme;
    final TextTheme text = _textTheme();
    const StadiumBorder pill = StadiumBorder();
    const Size buttonSize = Size(64, 52);
    final RoundedRectangleBorder cardShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radiusLarge),
      side: BorderSide(color: Colors.white.withValues(alpha: 0.06)),
    );
    final OutlineInputBorder inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(radiusMedium),
      borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.06)),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      fontFamily: _bodyFont,
      textTheme: text,
      scaffoldBackgroundColor: AppColors.black,
      canvasColor: AppColors.surface,
      splashFactory: InkSparkle.splashFactory,
      // Transition douce (fondu + légère montée) ; iOS garde le glissement
      // natif pour conserver le geste de retour depuis le bord de l'écran.
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: <TargetPlatform, PageTransitionsBuilder>{
          TargetPlatform.android: SoftPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.windows: SoftPageTransitionsBuilder(),
          TargetPlatform.linux: SoftPageTransitionsBuilder(),
          TargetPlatform.fuchsia: SoftPageTransitionsBuilder(),
        },
      ),
      extensions: const <ThemeExtension<dynamic>>[AppPalette.dark],
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.black,
        foregroundColor: AppColors.ivory,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: text.titleLarge?.copyWith(
          color: AppColors.goldLight,
          fontSize: 22,
          fontWeight: FontWeight.w700,
        ),
        toolbarHeight: 64,
        iconTheme: const IconThemeData(color: AppColors.goldLight),
        actionsIconTheme: const IconThemeData(color: AppColors.goldLight),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surfaceMid,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.black,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: cardShape,
        clipBehavior: Clip.antiAlias,
      ),
      dividerTheme: DividerThemeData(
        color: Colors.white.withValues(alpha: 0.07),
        thickness: 1,
        space: 24,
      ),
      iconTheme: const IconThemeData(color: AppColors.ivory),
      listTileTheme: ListTileThemeData(
        iconColor: AppColors.gold,
        textColor: AppColors.ivory,
        subtitleTextStyle: text.bodySmall,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.gold,
          foregroundColor: AppColors.onGold,
          disabledBackgroundColor: AppColors.surfaceHigh,
          disabledForegroundColor: AppColors.muted,
          minimumSize: buttonSize,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: pill,
          textStyle: text.labelLarge?.copyWith(fontSize: 15),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.surfaceHigh,
          foregroundColor: AppColors.goldLight,
          minimumSize: buttonSize,
          elevation: 0,
          shape: pill,
          textStyle: text.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style:
            OutlinedButton.styleFrom(
              foregroundColor: AppColors.ivory,
              backgroundColor: Colors.white.withValues(alpha: 0.02),
              minimumSize: buttonSize,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
              shape: pill,
              side: BorderSide(color: AppColors.gold.withValues(alpha: 0.45)),
              textStyle: text.labelLarge,
            ).copyWith(
              iconColor: const WidgetStatePropertyAll<Color>(AppColors.gold),
            ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.gold,
          shape: pill,
          textStyle: text.labelLarge,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(foregroundColor: AppColors.goldLight),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: AppColors.gold,
        foregroundColor: AppColors.onGold,
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusLarge),
        ),
        extendedTextStyle: text.labelLarge,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceLow,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 16,
        ),
        labelStyle: text.bodyMedium?.copyWith(color: AppColors.muted),
        floatingLabelStyle: text.bodyMedium?.copyWith(
          color: AppColors.goldLight,
        ),
        hintStyle: text.bodyMedium?.copyWith(
          color: AppColors.muted.withValues(alpha: 0.7),
        ),
        helperStyle: text.bodySmall,
        prefixIconColor: AppColors.gold,
        suffixIconColor: AppColors.muted,
        border: inputBorder,
        enabledBorder: inputBorder,
        disabledBorder: inputBorder,
        focusedBorder: inputBorder.copyWith(
          borderSide: const BorderSide(color: AppColors.gold, width: 1.5),
        ),
        errorBorder: inputBorder.copyWith(
          borderSide: const BorderSide(color: AppColors.ruby),
        ),
        focusedErrorBorder: inputBorder.copyWith(
          borderSide: const BorderSide(color: AppColors.ruby, width: 1.5),
        ),
      ),
      dropdownMenuTheme: DropdownMenuThemeData(
        menuStyle: MenuStyle(
          backgroundColor: const WidgetStatePropertyAll<Color>(
            AppColors.surfaceHigh,
          ),
          shape: WidgetStatePropertyAll<OutlinedBorder>(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(radiusMedium),
            ),
          ),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: AppColors.surfaceHigh,
        surfaceTintColor: Colors.transparent,
        textStyle: text.bodyMedium,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.06)),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        modalBackgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: AppColors.gold.withValues(alpha: 0.6),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surfaceMid,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: text.titleLarge,
        contentTextStyle: text.bodyMedium,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(26),
          side: BorderSide(color: AppColors.gold.withValues(alpha: 0.2)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.surfaceHighest,
        contentTextStyle: text.bodyMedium,
        actionTextColor: AppColors.gold,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surfaceHigh,
        selectedColor: AppColors.goldContainer,
        disabledColor: AppColors.surfaceLow,
        checkmarkColor: AppColors.goldLight,
        labelStyle: text.labelMedium?.copyWith(color: AppColors.ivory),
        secondaryLabelStyle: text.labelMedium?.copyWith(
          color: AppColors.goldLight,
        ),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          backgroundColor: AppColors.surfaceLow,
          foregroundColor: AppColors.muted,
          selectedBackgroundColor: AppColors.goldContainer,
          selectedForegroundColor: AppColors.goldLight,
          side: BorderSide(color: AppColors.gold.withValues(alpha: 0.3)),
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: AppColors.goldLight,
        unselectedLabelColor: AppColors.muted,
        indicatorColor: AppColors.gold,
        dividerColor: Colors.white.withValues(alpha: 0.06),
        labelStyle: text.labelLarge,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.goldContainer,
        surfaceTintColor: Colors.transparent,
        iconTheme: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
          return IconThemeData(
            color: states.contains(WidgetState.selected)
                ? AppColors.goldLight
                : AppColors.muted,
          );
        }),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
          return states.contains(WidgetState.selected)
              ? AppColors.gold
              : Colors.transparent;
        }),
        checkColor: const WidgetStatePropertyAll<Color>(AppColors.onGold),
        side: const BorderSide(color: AppColors.outline, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
          return states.contains(WidgetState.selected)
              ? AppColors.gold
              : AppColors.outline;
        }),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
          return states.contains(WidgetState.selected)
              ? AppColors.onGold
              : AppColors.muted;
        }),
        trackColor: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
          return states.contains(WidgetState.selected)
              ? AppColors.gold
              : AppColors.surfaceHigh;
        }),
        trackOutlineColor: const WidgetStatePropertyAll<Color>(
          Colors.transparent,
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.gold,
        linearTrackColor: AppColors.surfaceHigh,
        circularTrackColor: Colors.transparent,
      ),
      badgeTheme: const BadgeThemeData(
        backgroundColor: AppColors.gold,
        textColor: AppColors.onGold,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: AppColors.surfaceHighest,
          borderRadius: BorderRadius.circular(radiusSmall),
        ),
        textStyle: text.bodySmall?.copyWith(color: AppColors.ivory),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: AppColors.gold,
        selectionColor: AppColors.gold.withValues(alpha: 0.35),
        selectionHandleColor: AppColors.gold,
      ),
      expansionTileTheme: const ExpansionTileThemeData(
        iconColor: AppColors.gold,
        collapsedIconColor: AppColors.muted,
        shape: Border(),
        collapsedShape: Border(),
      ),
    );
  }
}
