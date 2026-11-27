import 'package:flutter/material.dart';

class AppTheme {
  AppTheme._();

  // Couleur provisoire : à remplacer par la charte graphique de l'église.
  static const Color _seedColor = Color(0xFF1F3A5F);

  static ThemeData light() {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: _seedColor),
    );
  }
}
