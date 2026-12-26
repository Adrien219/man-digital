import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:man_digital/core/access/access_control.dart';
import 'package:man_digital/core/database/app_database.dart';
import 'package:man_digital/core/export/report.dart';
import 'package:man_digital/core/network/api_client.dart';
import 'package:man_digital/features/accounting/models/accounting_models.dart';
import 'package:man_digital/features/accounting/models/accounting_reports.dart';
import 'package:man_digital/features/accounting/providers/accounting_providers.dart';
import 'package:man_digital/features/accounting/providers/accounting_repository.dart';
import 'package:man_digital/features/accounting/screens/accounting_home_screen.dart';
import 'package:man_digital/features/accounting/screens/count_sheets_screen.dart';
import 'package:man_digital/features/accounting/screens/expenses_screen.dart';
import 'package:man_digital/features/accounting/screens/report_screens.dart';
import 'package:man_digital/features/auth/models/user_model.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Serveur simulé : répond selon le chemin, ou coupe le réseau.
class FakeServer implements HttpClientAdapter {
  bool offline = false;
  int status = 201;
  Object? Function(String method, String path) reply = (_, _) =>
      <String, dynamic>{};
  final List<(String, String, Object?)> requests =
      <(String, String, Object?)>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (offline) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
      );
    }
    requests.add((options.method, options.path, options.data));
    return ResponseBody.fromString(
      jsonEncode(
        status >= 400
            ? <String, String>{'detail': 'Refusé'}
            : reply(options.method, options.path),
      ),
      status,
      headers: <String, List<String>>{
        'content-type': <String>['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class TreasurerAuth extends AuthNotifier {
  @override
  AuthState build() => const AuthState(
    user: UserModel(
      id: 'user-1',
      phoneNumber: '+243810000001',
      role: UserRole.treasurer,
    ),
    accessToken: 'access',
    refreshToken: 'refresh',
  );
}

Map<String, dynamic> _reportJson() => <String, dynamic>{
  'year': 2026,
  'month': 11,
  'is_closed': false,
  'exchange_rate': <String, dynamic>{
    'rate_date': '2026-11-01',
    'cdf_per_usd': '2850.0000',
  },
  'currencies': <String, dynamic>{
    'USD': <String, dynamic>{
      'income': <Map<String, dynamic>>[
        <String, dynamic>{
          'key': 'x',
          'label': 'Offrandes',
          'amount': '300.00',
          'previous': '100.00',
          'variation': '200.00',
        },
      ],
      'expenses': <Object?>[],
      'total_income': '300.00',
      'total_expenses': '50.00',
      'result': '250.00',
      'previous_total_income': '100.00',
      'previous_total_expenses': '0.00',
      'previous_result': '100.00',
    },
    'CDF': <String, dynamic>{
      'income': <Object?>[],
      'expenses': <Object?>[],
      'total_income': '0.00',
      'total_expenses': '0.00',
      'result': '0.00',
      'previous_total_income': '0.00',
      'previous_total_expenses': '0.00',
      'previous_result': '0.00',
    },
  },
  'accounts': <Map<String, dynamic>>[
    <String, dynamic>{
      'name': 'Caisse espèces USD',
      'currency': 'USD',
      'opening': '100.00',
      'entries': '300.00',
      'exits': '250.00',
      'closing': '150.00',
    },
  ],
  'consolidated_usd': <String, dynamic>{
    'total_income': '300.00',
    'total_expenses': '50.00',
    'result': '250.00',
    'cash': '150.00',
  },
  'count_sheets': <String, dynamic>{
    'count': 1,
    'not_posted': 0,
    'discrepancies': <Map<String, dynamic>>[
      <String, dynamic>{
        'service_label': 'Culte LUMIÈRE',
        'currency': 'USD',
        'first_count': '85.00',
        'second_count': '80.00',
        'difference': '-5.00',
        'comment': 'Billet retrouvé',
      },
    ],
  },
  'pending_expenses': <String, dynamic>{
    'count': 2,
    'totals': <String, dynamic>{},
  },
  'uncashed_donations': <String, dynamic>{},
  'unassigned_operations': 0,
};
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues(<String, Object>{});

  group('Bordereau de comptage', () {
    test('le total du billetage additionne coupures × billets', () {
      expect(countTotal(<int, int>{20: 3, 10: 2, 1: 5}), 85);
      expect(countTotal(<int, int>{}), 0);
    });

    test("l'écart de ventilation est arrondi au centime", () {
      final Map<int, int> counts = <int, int>{20: 3, 10: 2, 1: 5};
      expect(allocationGap(counts, <double>[50, 35]), 0);
      expect(allocationGap(counts, <double>[50.1, 34.8]), 0.1);
      expect(allocationGap(counts, <double>[60]), 25);
    });

    test('le premier comptage masqué par le serveur reste inconnu', () {
      final Map<String, dynamic> json = <String, dynamic>{
        'id': 's1',
        'service_date': '2026-12-20',
        'service_label': 'Culte dominical',
        'currency': 'USD',
        'cash_account_id': 'c1',
        'first_counter_user_id': 'u1',
        'first_count_total': null,
        'status': 'en_attente_second_comptage',
        'lines': <Object?>[],
      };
      expect(CountSheet.fromJson(json).firstCountTotal, isNull);
      json['first_count_total'] = '85.00';
      expect(CountSheet.fromJson(json).firstCountTotal, 85);
    });
  });

  group('Relevé Mobile Money collé', () {
    test(
      "lit les lignes, ignore l'en-tête et signale les lignes illisibles",
      () {
        final ParsedStatement parsed = parseStatementText(
          'Référence;Date;Montant;Frais\n'
          'MP-1;10/10/2026;20,00;0,40\n'
          '\n'
          'MP-2\t2026-10-11\t30\t0.6\n'
          'MP-3;32/10/2026;5;0\n'
          'MP-4,2026-10-12,12.5\n',
        );
        expect(parsed.lines.map((StatementLine l) => l.externalRef), <String>[
          'MP-1',
          'MP-2',
          'MP-4',
        ]);
        expect(parsed.lines.first.date, DateTime(2026, 10, 10));
        expect(parsed.lines.first.amount, 20);
        expect(parsed.lines.first.fee, 0.4);
        expect(parsed.lines.last.fee, 0);
        expect(parsed.rejectedLineNumbers, <int>[5]);
        expect(parsed.lines.first.toJson(), <String, String>{
          'external_ref': 'MP-1',
          'date': '2026-10-10',
          'amount': '20.00',
          'fee': '0.40',
        });
      },
    );
  });

  group('Droits comptables (miroir du serveur)', () {
    test('le pasteur lit et approuve sans écrire, le secrétaire compte', () {
      expect(canViewAccounting(UserRole.pastor), isTrue);
      expect(canWriteAccounting(UserRole.pastor), isFalse);
      expect(canApproveExpense(UserRole.pastor), isTrue);
      expect(canWriteAccounting(UserRole.treasurer), isTrue);
      expect(canApproveExpense(UserRole.treasurer), isFalse);
      expect(canCountOfferings(UserRole.secretary), isTrue);
      expect(canViewAccounting(UserRole.secretary), isFalse);
      expect(canRequestExpense(UserRole.departmentLeader), isTrue);
      expect(canOpenAccounting(UserRole.member), isFalse);
      expect(canOpenAccounting(UserRole.visitor), isFalse);
    });
  });

  group('Hors ligne', () {
    late AppDatabase db;
    late FakeServer server;
    late ProviderContainer container;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      server = FakeServer();
      final Dio dio = Dio(BaseOptions(baseUrl: 'http://serveur.test/api/v1'))
        ..httpClientAdapter = server;
      container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          dioProvider.overrideWithValue(dio),
          authProvider.overrideWith(TreasurerAuth.new),
        ],
      );
    });

    tearDown(() async {
      container.dispose();
      await db.close();
    });

    AccountingRepository repo() => container.read(accountingRepositoryProvider);

    test(
      'une création sans réseau part en file puis est envoyée au retour',
      () async {
        server.offline = true;
        final SubmitOutcome outcome = await repo().submit(
          '/depenses',
          <String, dynamic>{'id': 'dep-1', 'amount': '10.00'},
          label: 'Demande de dépense : câbles',
        );
        expect(outcome, SubmitOutcome.queued);
        expect(await db.select(db.accountingOutboxTable).get(), hasLength(1));

        expect(await repo().flushOutbox(), 0);
        server.offline = false;
        expect(await repo().flushOutbox(), 1);
        expect(await db.select(db.accountingOutboxTable).get(), isEmpty);
        final (String method, String path, Object? body) =
            server.requests.single;
        expect((method, path), ('POST', '/comptabilite/depenses'));
        expect((body as Map<String, dynamic>)['id'], 'dep-1');
      },
    );

    test(
      'un refus du serveur reste visible dans la file, sans renvoi',
      () async {
        server.offline = true;
        await repo().submit('/bordereaux', <String, dynamic>{
          'id': 'b-1',
        }, label: 'Bordereau');
        server
          ..offline = false
          ..status = 422;
        expect(await repo().flushOutbox(), 0);
        final List<AccountingOutboxTableData> items = await db
            .select(db.accountingOutboxTable)
            .get();
        expect(items.single.lastError, 'Refusé');
        expect(await repo().flushOutbox(), 0);
        expect(server.requests, hasLength(1));
        await repo().discard('b-1');
        expect(await db.select(db.accountingOutboxTable).get(), isEmpty);
      },
    );

    test('un refus en ligne est remonté, jamais mis en file', () async {
      server.status = 403;
      await expectLater(
        repo().submit('/operations', <String, dynamic>{
          'id': 'op-1',
        }, label: 'Opération'),
        throwsA(isA<DioException>()),
      );
      expect(await db.select(db.accountingOutboxTable).get(), isEmpty);
    });

    test('les caisses restent lisibles hors ligne depuis le cache', () async {
      server.reply = (_, _) => <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 'c-1',
          'name': 'Caisse espèces USD',
          'kind': 'especes',
          'currency': 'USD',
          'balance': '150.00',
          'is_active': true,
        },
      ];
      server.status = 200;
      final List<CashAccount> online = await container.read(
        cashAccountsProvider.future,
      );
      expect(online.single.balance, 150);

      server.offline = true;
      final Cached<Object?> cached = await repo().fetch('/caisses');
      expect(cached.fromCache, isTrue);
      expect(
        (cached.data as List<Object?>).single,
        isA<Map<String, dynamic>>(),
      );

      await expectLater(repo().fetch('/taux'), throwsA(isA<DioException>()));
    });
  });

  group('Rapports', () {
    late AppLocalizations l10n;

    setUpAll(() async {
      l10n = await AppLocalizations.delegate.load(const Locale('fr'));
    });

    Map<String, dynamic> report() => _reportJson();

    test(
      'le rapport mensuel compare au mois précédent et liste les écarts',
      () {
        final Report doc = buildMonthlyReport(
          l10n,
          report(),
          monthText: 'novembre 2026',
        );
        expect(doc.title, contains('novembre 2026'));
        expect(doc.fileName, 'rapport_2026_11');
        final String csv = utf8.decode(doc.toCsv());
        expect(csv, contains('"Offrandes";"300,00";"100,00";"200,00"'));
        expect(
          csv,
          contains(
            '"Caisse espèces USD";"100,00";"300,00";"250,00";"150,00";"USD"',
          ),
        );
        expect(csv, contains('-5,00'));
        expect(doc.toText(), contains('1 USD = 2850.00 CDF'));
        // Une devise sans mouvement n'ajoute pas de tableau vide.
        expect(
          doc.sections.where(
            (ReportSection s) => s.title == l10n.accIncomeOf('CDF'),
          ),
          isEmpty,
        );
      },
    );

    test("l'attestation annuelle reprend les dons et leurs reçus", () {
      final Report doc = buildAnnualStatement(l10n, <String, dynamic>{
        'number': 'ATT-2026-ABCD1234',
        'year': 2026,
        'member': <String, dynamic>{
          'first_name': 'Esther',
          'last_name': 'Démo',
        },
        'donations': <Map<String, dynamic>>[
          <String, dynamic>{
            'date': '2026-03-01',
            'type': 'dime',
            'amount': '10.00',
            'currency': 'USD',
            'receipt_number': 'REC-2026-000001',
          },
        ],
        'totals': <String, dynamic>{
          'USD': <String, dynamic>{'dime': '10.00', 'total': '10.00'},
        },
      });
      expect(doc.subtitle, contains('Esther Démo'));
      final String text = doc.toText();
      expect(text, contains('ATT-2026-ABCD1234'));
      expect(text, contains('REC-2026-000001'));
      expect(text, contains('10.00 USD'));
    });
  });

  group('Écrans', () {
    Object? reply(String method, String path) => switch (path) {
      '/comptabilite/caisses' => <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 'c-1',
          'name': 'Caisse espèces USD',
          'kind': 'especes',
          'currency': 'USD',
          'balance': '150.00',
          'is_active': true,
        },
      ],
      '/comptabilite/rubriques' => <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 'r-1',
          'code': 'offrande',
          'label': 'Offrandes',
          'direction': 'entree',
          'is_system': false,
        },
      ],
      '/comptabilite/depenses' => <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 'd-1',
          'requested_by_user_id': 'user-2',
          'category_id': 'r-1',
          'amount': '60.00',
          'currency': 'USD',
          'description': 'Câbles pour la sono',
          'status': 'soumise',
          'created_at': '2026-11-10T10:00:00Z',
        },
      ],
      '/comptabilite/rapports/mensuel' => _reportJson(),
      _ => <Object?>[],
    };

    Future<void> pump(WidgetTester tester, Widget screen) async {
      // Écran de téléphone haut : tout le formulaire est construit d'un coup.
      tester.view
        ..physicalSize = const Size(420, 2400)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      // Animations réduites : les effets d'ambiance ne tournent pas en boucle.
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final AppDatabase db = AppDatabase(NativeDatabase.memory());
      final FakeServer server = FakeServer()
        ..status = 200
        ..reply = reply;
      final Dio dio = Dio(BaseOptions(baseUrl: 'http://serveur.test/api/v1'))
        ..httpClientAdapter = server;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            dioProvider.overrideWithValue(dio),
            authProvider.overrideWith(TreasurerAuth.new),
            // La file d'envoi est couverte plus haut ; ici elle est vide.
            accountingOutboxProvider.overrideWith(
              (Ref ref) => Stream<List<AccountingOutboxTableData>>.value(
                const <AccountingOutboxTableData>[],
              ),
            ),
          ],
          child: MaterialApp(
            locale: const Locale('fr'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: screen,
          ),
        ),
      );
      // Laisse les réponses du serveur simulé arriver, puis dessine.
      for (int i = 0; i < 5; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        // Hors du temps simulé : drift ferme ses flux sur de vrais minuteurs.
        await tester.runAsync(db.close);
      });
    }

    testWidgets(
      "l'espace Comptabilité affiche les caisses et les fonctions du trésorier",
      (WidgetTester tester) async {
        await pump(tester, const AccountingHomeScreen());
        expect(find.text('Caisse espèces USD'), findsOneWidget);
        expect(find.text('150.00 USD'), findsOneWidget);
        expect(find.text('Bordereaux de comptage'), findsOneWidget);
        // Sur téléphone, les réglages s'ouvrent par le bouton du haut.
        await tester.tap(find.byTooltip('Réglages de la page'));
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.text('Clôtures mensuelles'), findsOneWidget);
        expect(find.text('Paramètres de la comptabilité'), findsOneWidget);
      },
    );

    testWidgets('le bordereau calcule le total du billetage', (
      WidgetTester tester,
    ) async {
      await pump(tester, const CountSheetFormScreen());
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Billets de 20 USD'),
        '3',
      );
      await tester.pump();
      expect(find.text('Total compté : 60.00 USD'), findsOneWidget);
      expect(find.text('Reste à ventiler : 60.00 USD'), findsOneWidget);
    });

    testWidgets('les demandes de dépense s\'affichent avec leur statut', (
      WidgetTester tester,
    ) async {
      await pump(tester, const ExpensesScreen());
      expect(find.text('Câbles pour la sono'), findsOneWidget);
      expect(
        find.text('Offrandes · En attente d\'approbation'),
        findsOneWidget,
      );
    });

    testWidgets('le rapport mensuel s\'affiche', (WidgetTester tester) async {
      await pump(tester, const MonthlyReportScreen());
      expect(find.text('Total des recettes'), findsWidgets);
      expect(find.text('Offrandes'), findsOneWidget);
    });
  });
}
