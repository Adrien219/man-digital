import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:man_digital/core/router/app_shell.dart';
import 'package:man_digital/core/theme/app_theme.dart';
import 'package:man_digital/core/widgets/gold_nav_bar.dart';
import 'package:man_digital/features/auth/models/user_model.dart';

void main() {
  group('onglets visibles selon le rôle', () {
    test('sans connexion : accueil et profil seulement', () {
      expect(visibleTabs(null), <ShellTab>[ShellTab.home, ShellTab.profile]);
    });

    test('visiteur : pas d’annuaire ni de départements', () {
      expect(visibleTabs(UserRole.visitor), <ShellTab>[
        ShellTab.home,
        ShellTab.giving,
        ShellTab.profile,
      ]);
    });

    test('membre et trésorier : pas d’annuaire', () {
      for (final UserRole role in <UserRole>[
        UserRole.member,
        UserRole.treasurer,
      ]) {
        expect(visibleTabs(role), <ShellTab>[
          ShellTab.home,
          ShellTab.departments,
          ShellTab.giving,
          ShellTab.profile,
        ]);
      }
    });

    test(
      'secrétaire, pasteur, chef de département, super admin : les cinq onglets',
      () {
        for (final UserRole role in <UserRole>[
          UserRole.secretary,
          UserRole.pastor,
          UserRole.departmentLeader,
          UserRole.superAdmin,
        ]) {
          expect(visibleTabs(role), ShellTab.values);
        }
      },
    );
  });

  testWidgets('la barre de navigation signale l’onglet touché', (
    WidgetTester tester,
  ) async {
    int? tapped;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: Scaffold(
          bottomNavigationBar: GoldNavBar(
            selectedIndex: 0,
            onSelected: (int i) => tapped = i,
            items: const <GoldNavItem>[
              GoldNavItem(
                icon: Icons.home_outlined,
                selectedIcon: Icons.home,
                label: 'Accueil',
              ),
              GoldNavItem(
                icon: Icons.person_outline,
                selectedIcon: Icons.person,
                label: 'Profil',
              ),
            ],
          ),
        ),
      ),
    );
    expect(find.byIcon(Icons.home), findsOneWidget);
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    expect(tapped, 1);
  });
}
