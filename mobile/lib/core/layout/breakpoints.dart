import 'package:flutter/widgets.dart';

/// Largeur à partir de laquelle l'application passe au format bureau :
/// navigation à gauche, contenu au centre, réglages de la page à droite.
const double kDesktopBreakpoint = 1100;

bool isDesktopWidth(double width) => width >= kDesktopBreakpoint;

bool isDesktop(BuildContext context) =>
    isDesktopWidth(MediaQuery.sizeOf(context).width);
