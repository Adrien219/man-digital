import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:man_digital/core/database/app_database.dart';
import 'package:man_digital/features/auth/models/user_model.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/features/finance/models/donation_model.dart';
import 'package:man_digital/features/finance/models/financial_transaction_model.dart';

// -----------------------------------------------------------------------------
// 1. ContrÃ´le d'accÃ¨s (RBAC strict)
// -----------------------------------------------------------------------------

/// RÃ´les autorisÃ©s sur le tableau de bord trÃ©sorier et les Ã©critures globales.
const Set<UserRole> treasurerRoles = <UserRole>{
  UserRole.treasurer,
  UserRole.pastor,
  UserRole.superAdmin,
};

/// Un `member` ou un `visitor` n'a jamais accÃ¨s au tableau de bord trÃ©sorier.
bool canViewTreasurerDashboard(UserRole? role) =>
    role != null && treasurerRoles.contains(role);

/// Enregistrement / modification d'une Ã©criture comptable globale.
bool canRecordAccountingEntry(UserRole? role) =>
    canViewTreasurerDashboard(role);

// -----------------------------------------------------------------------------
// 2. AgrÃ©gats trÃ©sorerie
// -----------------------------------------------------------------------------

double _round2(double value) => (value * 100).roundToDouble() / 100;

/// SynthÃ¨se d'une devise : entrÃ©es, sorties et solde net.
class CurrencySummary {
  const CurrencySummary({
    required this.currency,
    this.confirmedDonations = 0,
    this.manualEntries = 0,
    this.exits = 0,
  });

  final CurrencyCode currency;

  /// Dons confirmÃ©s par le serveur (statut `confirme` uniquement).
  final double confirmedDonations;

  /// EntrÃ©es saisies manuellement dans le journal de trÃ©sorerie.
  final double manualEntries;

  /// Sorties de caisse / banque.
  final double exits;

  /// Total des entrÃ©es = dons confirmÃ©s + entrÃ©es manuelles.
  double get entries => _round2(confirmedDonations + manualEntries);

  /// Solde net = entrÃ©es - sorties.
  double get balance => _round2(entries - exits);
}

class TreasurySummary {
  const TreasurySummary({required this.usd, required this.cdf});

  final CurrencySummary usd;
  final CurrencySummary cdf;

  CurrencySummary of(CurrencyCode currency) =>
      currency == CurrencyCode.usd ? usd : cdf;

  static const TreasurySummary empty = TreasurySummary(
    usd: CurrencySummary(currency: CurrencyCode.usd),
    cdf: CurrencySummary(currency: CurrencyCode.cdf),
  );
}

// -----------------------------------------------------------------------------
// 3. Repository offline-first (Drift + file de synchronisation + Dio)
// -----------------------------------------------------------------------------

class FinanceRepository {
  FinanceRepository(this._database, {Dio? dio}) : _dio = dio;

  final AppDatabase _database;

  /// `null` tant que l'intÃ©gration backend n'est pas branchÃ©e : le repository
  /// enregistre alors tout localement et alimente la file de synchronisation.
  final Dio? _dio;

  static const String donationsEndpoint = '/api/v1/donations';
  static const String transactionsEndpoint = '/api/v1/finance/transactions';

  /// Dons visibles par l'utilisateur courant.
  /// TrÃ©sorier / pasteur / superAdmin : tous les dons.
  /// Membre : uniquement ses propres dons.
  Future<List<DonationModel>> visibleDonations(UserModel? user) async {
    if (canViewTreasurerDashboard(user?.role)) {
      return _database.getActiveDonations();
    }
    final String? memberId = user?.memberId;
    if (memberId == null) {
      return const <DonationModel>[];
    }
    return _database.getActiveDonations(donorId: memberId);
  }

  /// Ã‰critures comptables globales : rÃ©servÃ©es aux rÃ´les de trÃ©sorerie.
  Future<List<FinancialTransactionModel>> visibleTransactions(
    UserModel? user,
  ) async {
    if (!canViewTreasurerDashboard(user?.role)) {
      return const <FinancialTransactionModel>[];
    }
    return _database.getActiveTransactions();
  }

  /// SynthÃ¨se calculÃ©e sÃ©parÃ©ment pour `USD` et `CDF`, hors enregistrements
  /// supprimÃ©s logiquement.
  Future<TreasurySummary> computeTreasurySummary() async {
    final List<DonationModel> donations = await _database.getActiveDonations();
    final List<FinancialTransactionModel> transactions =
        await _database.getActiveTransactions();

    double donationsUsd = 0;
    double donationsCdf = 0;
    for (final DonationModel donation in donations) {
      if (donation.status != DonationStatus.confirme) {
        continue;
      }
      if (donation.currency == CurrencyCode.usd) {
        donationsUsd += donation.amount;
      } else {
        donationsCdf += donation.amount;
      }
    }

    double entriesUsd = 0;
    double entriesCdf = 0;
    double exitsUsd = 0;
    double exitsCdf = 0;
    for (final FinancialTransactionModel entry in transactions) {
      final bool isUsd = entry.currency == CurrencyCode.usd;
      if (entry.direction == TransactionDirection.entree) {
        if (isUsd) {
          entriesUsd += entry.amount;
        } else {
          entriesCdf += entry.amount;
        }
      } else {
        if (isUsd) {
          exitsUsd += entry.amount;
        } else {
          exitsCdf += entry.amount;
        }
      }
    }

    return TreasurySummary(
      usd: CurrencySummary(
        currency: CurrencyCode.usd,
        confirmedDonations: _round2(donationsUsd),
        manualEntries: _round2(entriesUsd),
        exits: _round2(exitsUsd),
      ),
      cdf: CurrencySummary(
        currency: CurrencyCode.cdf,
        confirmedDonations: _round2(donationsCdf),
        manualEntries: _round2(entriesCdf),
        exits: _round2(exitsCdf),
      ),
    );
  }

  /// Enregistre un don hors ligne, puis tente l'envoi vers
  /// `POST /api/v1/donations` avec repli silencieux en file locale.
  Future<DonationModel> createDonation(DonationModel draft) async {
    final DonationModel stored = draft.copyWith(
      status: DonationStatus.initie,
      isSynced: false,
    );
    final DonationModel queued = await _database.saveDonationOffline(stored);
    return _pushDonation(queued);
  }

  Future<DonationModel> _pushDonation(DonationModel donation) async {
    final Dio? client = _dio;
    if (client == null) {
      return donation;
    }
    try {
      final Response<Map<String, dynamic>> response =
          await client.post<Map<String, dynamic>>(
        donationsEndpoint,
        data: donation.toJson(),
      );
      final Map<String, dynamic>? payload = response.data;
      if (payload == null) {
        return donation;
      }
      final DonationModel remote = DonationModel.fromJson(payload);
      // Le statut renvoyÃ© par le serveur n'Ã©crase pas la rÃ¨gle mÃ©tier :
      // `confirme` reste l'exclusivitÃ© du webhook serveur.
      final DonationModel merged = donation.copyWith(
        receiptNumber: remote.receiptNumber,
        donorName: remote.donorName,
        isSynced: true,
      );
      await _database.markDonationSynced(
        donationId: merged.id,
        receiptNumber: merged.receiptNumber,
      );
      return merged;
    } on DioException {
      // Repli silencieux : le don reste dans la file locale.
      return donation;
    } catch (_) {
      return donation;
    }
  }

  /// Enregistre une opÃ©ration comptable hors ligne, puis tente
  /// `POST /api/v1/finance/transactions` avec repli silencieux.
  Future<FinancialTransactionModel> recordTransaction(
    FinancialTransactionModel draft,
  ) async {
    final FinancialTransactionModel stored =
        await _database.saveTransactionOffline(draft);
    final Dio? client = _dio;
    if (client == null) {
      return stored;
    }
    try {
      final Response<Map<String, dynamic>> response =
          await client.post<Map<String, dynamic>>(
        transactionsEndpoint,
        data: stored.toJson(),
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        await _database.markTransactionSynced(stored.id);
        return stored.copyWith(isSynced: true);
      }
      return stored;
    } on DioException {
      return stored;
    } catch (_) {
      return stored;
    }
  }

  /// Suppression logique d'un don (aucun `DELETE` physique).
  Future<void> softDeleteDonation(String donationId) async {
    await _database.softDeleteDonation(donationId);
  }

  /// Suppression logique d'une opÃ©ration comptable.
  Future<void> softDeleteTransaction(String transactionId) async {
    await _database.softDeleteTransaction(transactionId);
  }

  /// âš ï¸ Pipeline serveur uniquement (webhook de confirmation).
  Future<void> applyServerConfirmation({
    required String donationId,
    String? receiptNumber,
  }) async {
    await _database.applyServerConfirmation(
      donationId: donationId,
      receiptNumber: receiptNumber,
    );
  }
}

// -----------------------------------------------------------------------------
// 4. Providers Riverpod 3 (Provider / FutureProvider / AsyncNotifier)
// -----------------------------------------------------------------------------

final financeDioProvider = Provider<Dio?>((ref) => null);

final financeRepositoryProvider = Provider<FinanceRepository>((ref) {
  return FinanceRepository(
    ref.watch(appDatabaseProvider),
    dio: ref.watch(financeDioProvider),
  );
});

/// Dons filtrÃ©s selon le rÃ´le de l'utilisateur courant.
class DonationsNotifier extends AsyncNotifier<List<DonationModel>> {
  @override
  Future<List<DonationModel>> build() async {
    final UserModel? user = ref.watch(authProvider).user;
    final FinanceRepository repository = ref.watch(financeRepositoryProvider);
    return repository.visibleDonations(user);
  }

  Future<DonationModel> recordDonation({
    required double amount,
    required CurrencyCode currency,
    required DonationType type,
    String? notes,
    bool isAnonymous = false,
  }) async {
    final UserModel? user = ref.read(authProvider).user;
    final FinanceRepository repository = ref.read(financeRepositoryProvider);
    final String? trimmedNotes = notes?.trim();

    final DonationModel draft = DonationModel(
      id: 'don-${DateTime.now().microsecondsSinceEpoch}',
      donorId: isAnonymous ? null : user?.memberId,
      donorName: isAnonymous ? null : user?.phoneNumber,
      amount: amount,
      currency: currency,
      type: type,
      status: DonationStatus.initie,
      notes: (trimmedNotes == null || trimmedNotes.isEmpty) ? null : trimmedNotes,
      createdAt: DateTime.now(),
      isSynced: false,
    );

    final DonationModel saved = await repository.createDonation(draft);
    final List<DonationModel> current =
        state.value ?? const <DonationModel>[];
    state = AsyncData<List<DonationModel>>(
      <DonationModel>[saved, ...current],
    );
    ref.invalidate(treasurySummaryProvider);
    return saved;
  }

  Future<void> softDeleteDonation(String donationId) async {
    final FinanceRepository repository = ref.read(financeRepositoryProvider);
    await repository.softDeleteDonation(donationId);
    final List<DonationModel> current =
        state.value ?? const <DonationModel>[];
    state = AsyncData<List<DonationModel>>(
      current
          .where((DonationModel donation) => donation.id != donationId)
          .toList(growable: false),
    );
    ref.invalidate(treasurySummaryProvider);
  }

  Future<void> refresh() async {
    state = const AsyncLoading<List<DonationModel>>();
    state = await AsyncValue.guard(build);
  }
}

final donationsProvider =
    AsyncNotifierProvider<DonationsNotifier, List<DonationModel>>(
  DonationsNotifier.new,
);

/// Journal des opÃ©rations comptables (accÃ¨s trÃ©sorerie uniquement).
class FinancialTransactionsNotifier
    extends AsyncNotifier<List<FinancialTransactionModel>> {
  @override
  Future<List<FinancialTransactionModel>> build() async {
    final UserModel? user = ref.watch(authProvider).user;
    final FinanceRepository repository = ref.watch(financeRepositoryProvider);
    return repository.visibleTransactions(user);
  }

  Future<FinancialTransactionModel> recordTransaction({
    required TransactionDirection direction,
    required String category,
    required double amount,
    required CurrencyCode currency,
    required String description,
    required String recordedByUserId,
    String? reference,
  }) async {
    final FinanceRepository repository = ref.read(financeRepositoryProvider);
    final String trimmedReference = (reference ?? '').trim();

    final FinancialTransactionModel draft = FinancialTransactionModel(
      id: 'txn-${DateTime.now().microsecondsSinceEpoch}',
      direction: direction,
      category: category.trim(),
      amount: amount,
      currency: currency,
      description: description.trim(),
      reference: trimmedReference.isEmpty ? null : trimmedReference,
      recordedByUserId: recordedByUserId,
      createdAt: DateTime.now(),
      isSynced: false,
    );

    final FinancialTransactionModel saved =
        await repository.recordTransaction(draft);
    final List<FinancialTransactionModel> current =
        state.value ?? const <FinancialTransactionModel>[];
    state = AsyncData<List<FinancialTransactionModel>>(
      <FinancialTransactionModel>[saved, ...current],
    );
    ref.invalidate(treasurySummaryProvider);
    return saved;
  }

  Future<void> softDeleteTransaction(String transactionId) async {
    final FinanceRepository repository = ref.read(financeRepositoryProvider);
    await repository.softDeleteTransaction(transactionId);
    final List<FinancialTransactionModel> current =
        state.value ?? const <FinancialTransactionModel>[];
    state = AsyncData<List<FinancialTransactionModel>>(
      current
          .where((FinancialTransactionModel entry) =>
              entry.id != transactionId)
          .toList(growable: false),
    );
    ref.invalidate(treasurySummaryProvider);
  }
}

final transactionsProvider =
    AsyncNotifierProvider<FinancialTransactionsNotifier,
        List<FinancialTransactionModel>>(
  FinancialTransactionsNotifier.new,
);

/// SynthÃ¨se trÃ©sorerie par devise, recalculÃ©e aprÃ¨s chaque Ã©criture.
final treasurySummaryProvider = FutureProvider<TreasurySummary>((ref) async {
  final FinanceRepository repository = ref.watch(financeRepositoryProvider);
  return repository.computeTreasurySummary();
});


