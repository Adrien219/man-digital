import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:man_digital/core/export/report.dart';
import 'package:man_digital/core/utils/format.dart';

void main() {
  test('Téléphone : accepte les formats locaux et renvoie +243 suivi de 9 chiffres', () {
    expect(normalizePhone('0812345678'), '+243812345678');
    expect(normalizePhone('243 812 345 678'), '+243812345678');
    expect(normalizePhone('+243812345678'), '+243812345678');
    expect(normalizePhone('+243 081 234 56 78'), '+243812345678');
    expect(normalizePhone('12345'), isNull);
    expect(normalizePhone('+24308123456789'), isNull);
    expect(normalizePhone('0912345678x'), '+243912345678');
  });

  test('Montant : virgule ou point, refuse zéro et valeurs invalides', () {
    expect(parseAmount('12,5'), 12.5);
    expect(parseAmount('1 000'), 1000);
    expect(parseAmount('0'), isNull);
    expect(parseAmount('abc'), isNull);
  });

  test('CSV : BOM, point-virgule, et neutralisation des formules', () {
    const report = Report(
      title: 'Test',
      fileName: 'test',
      sections: <ReportSection>[
        ReportSection(
          columns: <String>['Nom', 'Note'],
          rows: <List<String>>[
            <String>['Dupont "D"', '=HYPERLINK("x")'],
          ],
        ),
      ],
    );
    final List<int> bytes = report.toCsv();
    expect(bytes.take(3).toList(), <int>[0xEF, 0xBB, 0xBF]);
    final String csv = utf8.decode(bytes);
    expect(csv, contains('"Nom";"Note"'));
    expect(csv, contains('"Dupont ""D"""'));
    expect(csv, contains('"\'=HYPERLINK(""x"")"'));
  });
}
