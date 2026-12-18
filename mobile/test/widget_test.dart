import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:man_digital/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  testWidgets("l'écran d'accueil s'affiche en français", (
    WidgetTester tester,
  ) async {
    // Animations réduites : le fond animé et le carrousel ne tournent pas en boucle.
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

    await tester.pumpWidget(const ProviderScope(child: ManDigitalApp()));
    await tester.pumpAndSettle();

    expect(find.text('C.E.D.C Le Chandelier'), findsOneWidget);
    expect(
      find.text(
        "Bienvenue au Centre d'Évangélisation et de Discipolat Le Chandelier",
      ),
      findsOneWidget,
    );
    expect(find.text('Ramener les nations à genoux'), findsOneWidget);
    // Barre de navigation d'un visiteur non connecté : Accueil et Profil.
    expect(find.text('Accueil'), findsOneWidget);
    expect(find.text('Profil'), findsOneWidget);
    expect(find.text('Dons'), findsNothing);
  });

  testWidgets("l'écran d'ouverture s'efface puis laisse place à l'accueil", (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: ManDigitalApp()));
    await tester.pump(const Duration(milliseconds: 600));
    // Pendant l'ouverture, le nom de l'église est affiché deux fois (en-tête + ouverture).
    expect(find.text('C.E.D.C Le Chandelier'), findsNWidgets(2));
    await tester.pump(const Duration(milliseconds: 2400));
    expect(find.text('C.E.D.C Le Chandelier'), findsOneWidget);
    // Démonte l'application pour arrêter les animations d'ambiance.
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
