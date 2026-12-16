import 'package:flutter/material.dart';

/// Largeur à partir de laquelle un formulaire passe sur deux colonnes (PC, tablette).
const double formTwoColumnsBreakpoint = 720;

/// Disposition responsive des champs d'un formulaire.
///
/// - Téléphone : une colonne, comme avant.
/// - Grand écran : deux colonnes côte à côte.
/// - Les espacements purs (`SizedBox` avec hauteur seule) sont ignorés en mode deux colonnes.
/// - Un champ enveloppé dans [FormWide] occupe toute la largeur (notes, descriptions).
class FormColumns extends StatelessWidget {
  const FormColumns({super.key, required this.children, this.gap = 12});

  final List<Widget> children;
  final double gap;

  static bool _isSpacer(Widget widget) =>
      widget is SizedBox && widget.child == null && widget.width == null;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        if (constraints.maxWidth < formTwoColumnsBreakpoint) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          );
        }
        final double itemWidth = (constraints.maxWidth - gap) / 2;
        final List<Widget> items = <Widget>[
          for (final Widget child in children)
            if (!_isSpacer(child)) child,
        ];
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: <Widget>[
            for (final Widget child in items)
              SizedBox(
                width: child is FormWide ? constraints.maxWidth : itemWidth,
                child: child is FormWide ? child.child : child,
              ),
          ],
        );
      },
    );
  }
}

/// Champ qui occupe toute la largeur, même en mode deux colonnes.
class FormWide extends StatelessWidget {
  const FormWide({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}
