import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:man_digital/main.dart';

void main() {
  testWidgets("l'écran d'accueil s'affiche en français", (tester) async {
    await tester.pumpWidget(const ProviderScope(child: ManDigitalApp()));
    await tester.pumpAndSettle();

    expect(find.text('MAN Digital'), findsOneWidget);
    expect(
      find.text("Bienvenue à la Maison d'Adoration pour les Nations"),
      findsOneWidget,
    );
    expect(find.text('Ramener les nations à genoux'), findsOneWidget);
  });
}
