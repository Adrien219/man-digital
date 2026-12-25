import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:man_digital/core/export/report.dart';
import 'package:man_digital/core/widgets/refresh_action.dart';
import 'package:man_digital/features/accounting/screens/report_screens.dart';
import 'package:man_digital/l10n/app_localizations.dart';

Widget _app(Widget child, {double width = 390}) => MaterialApp(
  locale: const Locale('fr'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(
    appBar: AppBar(actions: <Widget>[if (child is RefreshAction) child]),
    body: child is RefreshAction
        ? const SizedBox()
        : Center(
            child: SizedBox(
              width: width,
              child: SingleChildScrollView(child: child),
            ),
          ),
  ),
);

const Report _report = Report(
  title: 'Rapport',
  fileName: 'rapport',
  sections: <ReportSection>[
    ReportSection(
      columns: <String>['Caisse', 'Solde initial', 'Entrées', 'Sorties'],
      rows: <List<String>>[
        <String>['Caisse espèces USD', '0,00', '25,00', '10,00'],
      ],
    ),
  ],
);

void main() {
  testWidgets('Actualiser montre le chargement puis confirme', (
    WidgetTester tester,
  ) async {
    int calls = 0;
    await tester.pumpWidget(
      _app(
        RefreshAction(
          onRefresh: () async {
            calls++;
            await Future<void>.delayed(const Duration(milliseconds: 50));
          },
        ),
      ),
    );
    await tester.tap(find.byIcon(Icons.refresh));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 60));
    await tester.pump();
    expect(calls, 1);
    expect(find.text('Données actualisées.'), findsOneWidget);
  });

  testWidgets('sur téléphone, un tableau de rapport devient des fiches', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_app(const ReportView(report: _report)));
    expect(find.byType(DataTable), findsNothing);
    expect(find.text('Sorties'), findsOneWidget);
    expect(find.text('10,00'), findsOneWidget);

    await tester.pumpWidget(
      _app(const ReportView(report: _report), width: 700),
    );
    expect(find.byType(DataTable), findsOneWidget);
  });
}
