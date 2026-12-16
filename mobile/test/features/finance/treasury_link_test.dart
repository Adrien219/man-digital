import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:man_digital/core/database/app_database.dart';
import 'package:man_digital/features/finance/models/donation_model.dart';
import 'package:man_digital/features/finance/models/financial_transaction_model.dart';
import 'package:man_digital/features/finance/providers/finance_provider.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late FinanceRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
    repo = container.read(financeRepositoryProvider);
    addTearDown(() async {
      container.dispose();
      await db.close();
    });
  });

  DonationModel donation() => DonationModel(
        id: 'don-linked',
        amount: 100,
        currency: CurrencyCode.usd,
        type: DonationType.dime,
        status: DonationStatus.initie,
        createdAt: DateTime(2026, 3, 1, 9),
      );

  FinancialTransactionModel entry({required String id, String? sourceId}) =>
      FinancialTransactionModel(
        id: id,
        direction: TransactionDirection.entree,
        category: 'encaissement',
        amount: 100,
        currency: CurrencyCode.usd,
        description: 'Encaissement du don confirmé',
        recordedByUserId: 'treasurer-1',
        createdAt: DateTime(2026, 3, 1, 10),
        sourceDonationId: sourceId,
      );

  test(
    'Un don confirmé et son encaissement lié ne sont comptés qu’une seule fois',
    () async {
      // Le client ne peut pas créer un don confirmé : le statut est forcé.
      await repo.createDonation(donation());
      await repo.applyServerConfirmation(donationId: 'don-linked');

      expect((await repo.fetchLinkableDonations()).length, 1);
      await repo.createTransaction(entry(id: 'txn-linked', sourceId: 'don-linked'));
      expect(await repo.fetchLinkableDonations(), isEmpty);

      final summary = await repo.computeTreasurySummary();
      expect(summary.usd.confirmedCashed, closeTo(100, 0.001));
      expect(summary.usd.confirmedNotCashed, closeTo(0, 0.001));
      expect(summary.usd.manualEntries, closeTo(0, 0.001));
      expect(summary.usd.entries, closeTo(100, 0.001));
      expect(summary.usd.balance, closeTo(100, 0.001));

      // Deuxième encaissement actif sur le même don : refusé (garde-fou).
      await expectLater(
        repo.createTransaction(entry(id: 'txn-duplicate', sourceId: 'don-linked')),
        throwsStateError,
      );

      // La confirmation serveur purge la file du don ; l'écriture reste en attente.
      final queue = await db.select(db.syncQueueTable).get();
      expect(queue.any((q) => q.entityType == 'donation' && q.operation == 'create'), isFalse);
      expect(queue.any((q) => q.entityType == 'transaction' && q.entityId == 'txn-linked'), isTrue);
      expect(queue.any((q) => q.entityId == 'txn-duplicate'), isFalse);

      final audit = await db.getAuditLogs();
      expect(audit.any((a) => a.entityType == 'transaction' && a.action == 'create'), isTrue);
    },
  );

  test(
    'Suppression logique : masquer l’encaissement rend le don à nouveau non encaissé',
    () async {
      await repo.createDonation(donation());
      await repo.applyServerConfirmation(donationId: 'don-linked');
      await repo.createTransaction(entry(id: 'txn-linked', sourceId: 'don-linked'));

      await repo.softDeleteTransaction('txn-linked', actorUserId: 'u-1', actorRole: 'treasurer');

      expect((await db.getActiveTransactions()), isEmpty);
      expect((await db.select(db.financialTransactionsTable).get()).length, 1);

      final afterTxDelete = await repo.computeTreasurySummary();
      expect(afterTxDelete.usd.confirmedNotCashed, closeTo(100, 0.001));
      expect(afterTxDelete.usd.entries, closeTo(100, 0.001));
      expect((await repo.fetchLinkableDonations()).length, 1);

      await repo.softDeleteDonation('don-linked', actorUserId: 'u-1', actorRole: 'treasurer');
      final afterDonDelete = await repo.computeTreasurySummary();
      expect(afterDonDelete.usd.entries, closeTo(0, 0.001));
      expect(afterDonDelete.usd.balance, closeTo(0, 0.001));

      final audit = await db.getAuditLogs();
      expect(audit.where((a) => a.action == 'soft_delete').length, 2);
    },
  );
}
