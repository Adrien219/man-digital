import 'package:flutter_test/flutter_test.dart';
import 'package:man_digital/features/accounting/screens/accounting_settings_screen.dart';

void main() {
  test('le code de rubrique est tiré du libellé, sans accents', () {
    expect(
      categoryCodeFromLabel('Fête de Noël', seed: 4821),
      'fete_de_noel_4821',
    );
    expect(categoryCodeFromLabel('  !!  ', seed: 7), 'rubrique_7');
    final String long = categoryCodeFromLabel('a' * 80, seed: 1);
    expect(long.length, lessThanOrEqualTo(50));
    expect(RegExp(r'^[a-z0-9_]+$').hasMatch(long), isTrue);
  });
}
