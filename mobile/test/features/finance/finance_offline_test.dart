import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:man_digital/core/database/app_database.dart';
import 'package:man_digital/features/auth/models/user_model.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/features/finance/models/donation_model.dart';
import 'package:man_digital/features/finance/models/financial_transaction_model.dart';
import 'package:man_digital/features/finance/providers/finance_provider.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    container = ProviderContainer(
  overrides: [appDatabaseProvider.overrideWithValue(db)],
  );
    addTearDown(() async {
      container.dispose();
      await db.close();
    });
  });

  DonationModel buildDonation({
    required String id,
    String? donorId,
    double amount = 10,
    CurrencyCode currency = CurrencyCode.usd,
    DonationType type = DonationType.dime,
    DonationStatus status = DonationStatus.initie,
  }) {
    return DonationModel(
      id: id,
      donorId: donorId,
      amount: amount,
      currency: currency,
      type: type,
      status: status,
      createdAt: DateTime(2026, 3, 1, 9, 30),
    );
  }

  FinancialTransactionModel buildTransaction({
    required String id,
    required TransactionDirection direction,
    required double amount,
    required CurrencyCode currency,
    String category = 'culte',
    String description = 'operation',
  }) {
    return FinancialTransactionModel(
      id: id,
      direction: direction,
      category: category,
      amount: amount,
      currency: currency,
      description: description,
      recordedByUserId: 'treasurer-1',
      createdAt: DateTime(2026, 3, 1, 11),
    );
  }

  test(
    'Enregistrement hors ligne d\'un don : statut initie et entrÃ©e dans la file de sync',
    () async {
      final FinanceRepository repo = container.read(financeRepositoryProvider);

      // Le client tente explicitement `confirme` : la rÃ¨gle mÃ©tier l'Ã©crase.
      final DonationModel saved = await repo.createDonation(
        buildDonation(
          id: 'don-1',
          donorId: 'member-1',
          amount: 25.5,
          status: DonationStatus.confirme,
        ),
      );

      expect(saved.status, DonationStatus.initie);
      expect(saved.status, isNot(DonationStatus.confirme));
      expect(saved.isSynced, isFalse);
      expect(saved.isPendingSync, isTrue);

      final int pending = await db.pendingSyncCount();
      expect(pending, 1);

      final List<DonationModel> active = await db.getActiveDonations();
      expect(active.length, 1);
      expect(active.single.id, 'don-1');
      expect(active.single.status, DonationStatus.initie);

      final List<SyncQueueTableData> queue =
          await db.select(db.syncQueueTable).get();
      expect(queue.length, 1);
      expect(queue.single.entityType, 'donation');
      expect(queue.single.entityId, 'don-1');
      expect(queue.single.operation, 'create');
    },
  );

  test(
    'Suppression logique : le don disparaÃ®t des listes actives mais la ligne est conservÃ©e',
    () async {
      final FinanceRepository repo = container.read(financeRepositoryProvider);

      await repo.createDonation(buildDonation(id: 'don-1', donorId: 'member-1'));
      await repo.createDonation(buildDonation(id: 'don-2', donorId: 'member-1'));

      expect((await db.getActiveDonations()).length, 2);

      await repo.softDeleteDonation('don-1');

      final List<DonationModel> active = await db.getActiveDonations();
      expect(active.length, 1);
      expect(active.single.id, 'don-2');

      // Aucune suppression physique : la ligne existe toujours en base.
      final List<DonationsTableData> raw =
          await db.select(db.donationsTable).get();
      expect(raw.length, 2);

      final DonationsTableData deleted =
          raw.firstWhere((DonationsTableData row) => row.id == 'don-1');
      expect(deleted.deletedAt, isNotNull);
      expect(deleted.status, DonationStatus.initie.code);
    },
  );

  test(
    'Suppression logique d\'une opÃ©ration comptable : masquÃ©e des listes actives',
    () async {
      final FinanceRepository repo = container.read(financeRepositoryProvider);

      await repo.recordTransaction(
        buildTransaction(
          id: 'txn-1',
          direction: TransactionDirection.entree,
          amount: 40,
          currency: CurrencyCode.usd,
        ),
      );
      await repo.recordTransaction(
        buildTransaction(
          id: 'txn-2',
          direction: TransactionDirection.sortie,
          amount: 15,
          currency: CurrencyCode.usd,
        ),
      );

      await repo.softDeleteTransaction('txn-2');

      final List<FinancialTransactionModel> active =
          await db.getActiveTransactions();
      expect(active.length, 1);
      expect(active.single.id, 'txn-1');

      final List<FinancialTransactionsTableData> raw =
          await db.select(db.financialTransactionsTable).get();
      expect(raw.length, 2);
      expect(
        raw.firstWhere(
          (FinancialTransactionsTableData row) => row.id == 'txn-2',
        ).deletedAt,
        isNotNull,
      );
    },
  );

  test(
    'RÃ©sumÃ© trÃ©sorerie : EntrÃ©es, Sorties et Solde calculÃ©s sÃ©parÃ©ment en USD et CDF',
    () async {
      final FinanceRepository repo = container.read(financeRepositoryProvider);

      // Dons crÃ©Ã©s hors ligne puis confirmÃ©s par le webhook serveur.
      await repo.createDonation(
        buildDonation(id: 'don-usd', donorId: 'member-1', amount: 100),
      );
      await repo.createDonation(
        buildDonation(
          id: 'don-cdf',
          donorId: 'member-1',
          amount: 5000,
          currency: CurrencyCode.cdf,
          type: DonationType.offrande,
        ),
      );
      // Don restÃ© `initie` : ne doit jamais entrer dans les entrÃ©es.
      await repo.createDonation(
        buildDonation(id: 'don-pending', donorId: 'member-1', amount: 999),
      );
      await repo.applyServerConfirmation(
        donationId: 'don-usd',
        receiptNumber: 'REC-2026-0001',
      );
      await repo.applyServerConfirmation(
        donationId: 'don-cdf',
        receiptNumber: 'REC-2026-0002',
      );

      await repo.recordTransaction(
        buildTransaction(
          id: 'txn-usd-in',
          direction: TransactionDirection.entree,
          amount: 50,
          currency: CurrencyCode.usd,
          category: 'offrande du culte',
        ),
      );
      await repo.recordTransaction(
        buildTransaction(
          id: 'txn-usd-out',
          direction: TransactionDirection.sortie,
          amount: 20,
          currency: CurrencyCode.usd,
          category: 'equipement',
        ),
      );
      await repo.recordTransaction(
        buildTransaction(
          id: 'txn-cdf-out',
          direction: TransactionDirection.sortie,
          amount: 1000,
          currency: CurrencyCode.cdf,
          category: 'transport',
        ),
      );

      final TreasurySummary summary = await repo.computeTreasurySummary();

      expect(summary.usd.confirmedDonations, closeTo(100, 0.001));
      expect(summary.usd.manualEntries, closeTo(50, 0.001));
      expect(summary.usd.entries, closeTo(150, 0.001));
      expect(summary.usd.exits, closeTo(20, 0.001));
      expect(summary.usd.balance, closeTo(130, 0.001));

      expect(summary.cdf.confirmedDonations, closeTo(5000, 0.001));
      expect(summary.cdf.manualEntries, closeTo(0, 0.001));
      expect(summary.cdf.entries, closeTo(5000, 0.001));
      expect(summary.cdf.exits, closeTo(1000, 0.001));
      expect(summary.cdf.balance, closeTo(4000, 0.001));
    },
  );

  test(
    'RBAC : tableau de bord trÃ©sorier refusÃ© aux membres, autorisÃ© aux trÃ©soriers',
    () {
      expect(canViewTreasurerDashboard(UserRole.member), isFalse);
      expect(canViewTreasurerDashboard(UserRole.visitor), isFalse);
      expect(canViewTreasurerDashboard(UserRole.secretary), isFalse);
      expect(canViewTreasurerDashboard(UserRole.departmentLeader), isFalse);
      expect(canViewTreasurerDashboard(null), isFalse);

      expect(canViewTreasurerDashboard(UserRole.treasurer), isTrue);
      expect(canViewTreasurerDashboard(UserRole.pastor), isTrue);
      expect(canViewTreasurerDashboard(UserRole.superAdmin), isTrue);

      expect(canRecordAccountingEntry(UserRole.member), isFalse);
      expect(canRecordAccountingEntry(UserRole.treasurer), isTrue);
      expect(canRecordAccountingEntry(UserRole.pastor), isTrue);
    },
  );

  test(
    'Un membre ne voit que ses propres dons et aucune Ã©criture comptable globale',
    () async {
      final FinanceRepository repo = container.read(financeRepositoryProvider);

      await repo.createDonation(buildDonation(id: 'don-a', donorId: 'member-1'));
      await repo.createDonation(buildDonation(id: 'don-b', donorId: 'member-2'));
      await repo.recordTransaction(
        buildTransaction(
          id: 'txn-1',
          direction: TransactionDirection.entree,
          amount: 70,
          currency: CurrencyCode.usd,
        ),
      );

      final AuthNotifier auth = container.read(authProvider.notifier);
      final bool logged = auth.loginOffline(
        phoneNumber: '+243810000002',
        password: 'secret',
        role: UserRole.member,
        memberId: 'member-1',
      );
      expect(logged, isTrue);

      final UserModel? member = container.read(authProvider).user;

      final List<DonationModel> donations = await repo.visibleDonations(member);
      expect(donations.length, 1);
      expect(donations.single.donorId, 'member-1');

      final List<FinancialTransactionModel> transactions =
          await repo.visibleTransactions(member);
      expect(transactions, isEmpty);
    },
  );
}

