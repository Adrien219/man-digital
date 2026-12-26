import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:man_digital/core/layout/breakpoints.dart';
import 'package:man_digital/core/layout/desktop_frame.dart';
import 'package:man_digital/features/auth/models/user_model.dart';
import 'package:man_digital/l10n/app_localizations_fr.dart';

void main() {
  final AppLocalizationsFr l10n = AppLocalizationsFr();

  test('le format bureau commence à 1100 px', () {
    expect(isDesktopWidth(1099), isFalse);
    expect(isDesktopWidth(1100), isTrue);
  });

  test('la navigation de gauche suit le rôle', () {
    List<String> paths(UserRole r) =>
        sideNavEntries(l10n, r).map((SideNavEntry e) => e.path).toList();
    expect(paths(UserRole.treasurer), contains('/comptabilite'));
    expect(paths(UserRole.treasurer), isNot(contains('/members')));
    expect(paths(UserRole.member), isNot(contains('/comptabilite')));
    expect(
      paths(UserRole.superAdmin),
      containsAll(<String>['/members', '/admin']),
    );
  });

  test("l'entrée active est celle du plus long début d'adresse", () {
    final List<SideNavEntry> entries = <SideNavEntry>[
      const SideNavEntry('/', Icons.home, 'Accueil'),
      const SideNavEntry('/comptabilite', Icons.wallet, 'Comptabilité'),
    ];
    expect(activeSideNavPath(entries, '/'), '/');
    expect(activeSideNavPath(entries, '/comptabilite/taux'), '/comptabilite');
    expect(activeSideNavPath(entries, '/comptabilites'), isNull);
  });
}
