import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:man_digital/core/access/access_control.dart';
import 'package:man_digital/core/database/app_database.dart';
import 'package:man_digital/core/network/authed_api.dart';
import 'package:man_digital/features/accounting/models/accounting_models.dart';
import 'package:man_digital/features/accounting/providers/accounting_repository.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';

final Provider<AccountingRepository> accountingRepositoryProvider =
    Provider<AccountingRepository>(
      (Ref ref) => AccountingRepository(
        db: ref.watch(appDatabaseProvider),
        api: ref.watch(authedApiProvider),
      ),
    );

/// Caisses avec solde pour les lecteurs de la comptabilité ; liste sans solde pour
/// les compteurs et demandeurs de dépense.
final FutureProvider<List<CashAccount>> cashAccountsProvider =
    FutureProvider<List<CashAccount>>((Ref ref) async {
      final bool reader = canViewAccounting(ref.watch(authProvider).user?.role);
      final List<Map<String, dynamic>> rows = await ref
          .watch(accountingRepositoryProvider)
          .fetchList(reader ? '/caisses' : '/caisses/choix');
      return rows.map(CashAccount.fromJson).toList(growable: false);
    });

/// Rubriques actives, hors rubriques système.
final FutureProvider<List<AccountingCategory>> categoriesProvider =
    FutureProvider<List<AccountingCategory>>((Ref ref) async {
      final List<Map<String, dynamic>> rows = await ref
          .watch(accountingRepositoryProvider)
          .fetchList('/rubriques');
      return rows
          .map(AccountingCategory.fromJson)
          .where((AccountingCategory c) => !c.isSystem)
          .toList(growable: false);
    });

final FutureProvider<List<CountSheet>> countSheetsProvider =
    FutureProvider<List<CountSheet>>((Ref ref) async {
      final List<Map<String, dynamic>> rows = await ref
          .watch(accountingRepositoryProvider)
          .fetchList('/bordereaux');
      return rows.map(CountSheet.fromJson).toList(growable: false);
    });

final FutureProvider<List<ExpenseRequest>> expensesProvider =
    FutureProvider<List<ExpenseRequest>>((Ref ref) async {
      final List<Map<String, dynamic>> rows = await ref
          .watch(accountingRepositoryProvider)
          .fetchList('/depenses');
      return rows.map(ExpenseRequest.fromJson).toList(growable: false);
    });

final FutureProvider<List<PendingDonation>> pendingDonationsProvider =
    FutureProvider<List<PendingDonation>>((Ref ref) async {
      final List<Map<String, dynamic>> rows = await ref
          .watch(accountingRepositoryProvider)
          .fetchList('/dons-a-encaisser');
      return rows.map(PendingDonation.fromJson).toList(growable: false);
    });

final FutureProvider<List<Map<String, dynamic>>> exchangeRatesProvider =
    FutureProvider<List<Map<String, dynamic>>>(
      (Ref ref) => ref.watch(accountingRepositoryProvider).fetchList('/taux'),
    );

final FutureProvider<List<Map<String, dynamic>>> closedPeriodsProvider =
    FutureProvider<List<Map<String, dynamic>>>(
      (Ref ref) =>
          ref.watch(accountingRepositoryProvider).fetchList('/clotures'),
    );

final FutureProvider<List<Map<String, dynamic>>> statementsProvider =
    FutureProvider<List<Map<String, dynamic>>>(
      (Ref ref) =>
          ref.watch(accountingRepositoryProvider).fetchList('/releves'),
    );

final reconciliationProvider =
    FutureProvider.family<Map<String, dynamic>, String>((
      Ref ref,
      String id,
    ) async {
      final Cached<Object?> result = await ref
          .watch(accountingRepositoryProvider)
          .fetch('/releves/$id/rapprochement');
      return result.data as Map<String, dynamic>;
    });

/// Rapport du mois (année, mois).
final monthlyReportProvider =
    FutureProvider.family<Cached<Object?>, (int, int)>(
      (Ref ref, (int, int) period) => ref
          .watch(accountingRepositoryProvider)
          .fetch(
            '/rapports/mensuel',
            query: <String, dynamic>{'annee': period.$1, 'mois': period.$2},
          ),
    );

/// Attestation (membre, année).
final annualStatementProvider =
    FutureProvider.family<Cached<Object?>, (String, int)>(
      (Ref ref, (String, int) key) => ref
          .watch(accountingRepositoryProvider)
          .fetch(
            '/attestations/${key.$1}',
            query: <String, dynamic>{'annee': key.$2},
          ),
    );

/// Noms des donateurs de cette année et de la précédente, pour la trésorerie qui
/// n'a pas accès à l'annuaire des membres. Vide tant que rien n'est chargé.
final Provider<Map<String, String>> donorNamesProvider =
    Provider<Map<String, String>>((Ref ref) {
      if (!canViewAccounting(ref.watch(authProvider).user?.role)) {
        return const <String, String>{};
      }
      final int year = DateTime.now().year;
      return <String, String>{
        for (final int y in <int>[year - 1, year])
          for (final (String id, String name)
              in ref.watch(donorsProvider(y)).value ??
                  const <(String, String)>[])
            id: name,
      };
    });

/// Membres ayant donné dans l'année (id, nom) : choix de l'attestation par le personnel.
final donorsProvider = FutureProvider.family<List<(String, String)>, int>((
  Ref ref,
  int year,
) async {
  final List<Map<String, dynamic>> rows = await ref
      .watch(accountingRepositoryProvider)
      .fetchList(
        '/attestations/donateurs',
        query: <String, dynamic>{'annee': year},
      );
  return <(String, String)>[
    for (final Map<String, dynamic> row in rows)
      (row['id'] as String, '${row['first_name']} ${row['last_name']}'),
  ];
});

final StreamProvider<List<AccountingOutboxTableData>> accountingOutboxProvider =
    StreamProvider<List<AccountingOutboxTableData>>(
      (Ref ref) => ref.watch(accountingRepositoryProvider).watchOutbox(),
    );

/// Recharge les listes après une écriture.
void refreshAccounting(WidgetRef ref) {
  ref.invalidate(cashAccountsProvider);
  ref.invalidate(countSheetsProvider);
  ref.invalidate(expensesProvider);
  ref.invalidate(pendingDonationsProvider);
  ref.invalidate(exchangeRatesProvider);
  ref.invalidate(closedPeriodsProvider);
  ref.invalidate(statementsProvider);
  ref.invalidate(reconciliationProvider);
  ref.invalidate(monthlyReportProvider);
}
