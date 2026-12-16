import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:man_digital/core/access/access_control.dart';
import 'package:man_digital/core/database/app_database.dart';
import 'package:man_digital/core/utils/uuid.dart';
import 'package:man_digital/features/auth/models/user_model.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/features/finance/models/donation_model.dart';
import 'package:man_digital/features/finance/models/financial_transaction_model.dart';
import 'package:man_digital/features/finance/models/treasury_calculator.dart';

/// Roles autorises sur le tableau de bord tresorier et les ecritures globales.
const Set<UserRole> treasurerRoles = <UserRole>{
  UserRole.treasurer,
  UserRole.pastor,
  UserRole.superAdmin,
};

// Compat: delegue aux fonctions centrales.
bool canViewTreasurerDashboard(UserRole? role) => canViewTreasury(role);
bool canRecordAccountingEntry(UserRole? role) => canViewTreasury(role);

/// Resume financier pour une devise donnee (calcule via TreasuryCalculator).
class CurrencySummary {
  const CurrencySummary({
    this.confirmedNotCashed = 0,
    this.confirmedCashed = 0,
    this.manualEntries = 0,
    this.exits = 0,
    this.currencyCode,
  });

  /// Dons confirmes non encore encaisses (source de verite).
  final double confirmedNotCashed;

  /// Dons confirmes encaisses (lies a une transaction entree).
  final double confirmedCashed;

  /// Entrees manuelles (transactions entree sans sourceDonationId).
  final double manualEntries;

  /// Sorties.
  final double exits;

  final CurrencyCode? currencyCode;
  CurrencyCode get currency => currencyCode ?? CurrencyCode.usd;

  /// Total dons confirmes (encaisses + non encaisses). Compat test/UI.
  double get confirmedDonations =>
      TreasuryCalculator.round2(confirmedNotCashed + confirmedCashed);

  /// Entrees totales = entrees manuelles + dons confirmes (une seule fois).
  double get entries =>
      TreasuryCalculator.round2(manualEntries + confirmedNotCashed + confirmedCashed);

  /// Solde = entrees - sorties.
  double get balance => TreasuryCalculator.round2(entries - exits);
}

class TreasurySummary {
  const TreasurySummary({
    this.usd = const CurrencySummary(),
    this.cdf = const CurrencySummary(),
    this.pendingSyncCount = 0,
    this.confirmedDonationsCount = 0,
  });

  final CurrencySummary usd;
  final CurrencySummary cdf;
  final int pendingSyncCount;
  final int confirmedDonationsCount;
}

class FinanceRepository {
  FinanceRepository({required this.db, this.onPendingSyncChanged});

  final AppDatabase db;
  final void Function()? onPendingSyncChanged;

  void _notifyPendingChanged() => onPendingSyncChanged?.call();

  /// Drift est la source de vérité : la liste affichée et les totaux lisent
  /// exactement les mêmes lignes actives. Les échanges avec le serveur passent
  /// uniquement par la synchronisation.
  Future<List<DonationModel>> fetchDonations({String? donorId}) async {
    return db.getActiveDonations(donorId: donorId);
  }

  Future<List<FinancialTransactionModel>> fetchTransactions() async {
    return db.getActiveTransactions();
  }

  /// Dons confirmés encore rattachables à une entrée de caisse (un seul
  /// encaissement actif par don confirmé).
  Future<List<DonationModel>> fetchLinkableDonations() async {
    final List<DonationModel> donations = await db.getActiveDonations();
    final List<FinancialTransactionModel> transactions =
        await db.getActiveTransactions();
    final Set<String> alreadyLinked = <String>{
      for (final t in transactions)
        if (t.direction == TransactionDirection.entree &&
            t.sourceDonationId != null &&
            t.sourceDonationId!.isNotEmpty)
          t.sourceDonationId!,
    };
    return donations
        .where((DonationModel d) =>
            d.status == DonationStatus.confirme &&
            !alreadyLinked.contains(d.id))
        .toList(growable: false);
  }

  Future<TreasurySummary> computeTreasurySummary() async {
    final List<DonationModel> donations = await db.getActiveDonations();
    final List<FinancialTransactionModel> transactions =
        await db.getActiveTransactions();
    final s = TreasuryCalculator.compute(donations: donations, transactions: transactions);
    final pending = await db.pendingSyncCount();
    return TreasurySummary(
      usd: CurrencySummary(
        confirmedNotCashed: s.usd.confirmedNotCashed,
        confirmedCashed: s.usd.confirmedCashed,
        manualEntries: s.usd.manualEntries,
        exits: s.usd.exits,
        currencyCode: CurrencyCode.usd,
      ),
      cdf: CurrencySummary(
        confirmedNotCashed: s.cdf.confirmedNotCashed,
        confirmedCashed: s.cdf.confirmedCashed,
        manualEntries: s.cdf.manualEntries,
        exits: s.cdf.exits,
        currencyCode: CurrencyCode.cdf,
      ),
      pendingSyncCount: pending,
      confirmedDonationsCount: s.confirmedDonationsCount,
    );
  }

  Future<DonationModel> createDonation(DonationModel donation, {String? actorUserId, String? actorRole}) async {
    final DonationModel local = await db.saveDonationOffline(donation, actorUserId: actorUserId, actorRole: actorRole);
    _notifyPendingChanged();
    return local;
  }

  Future<FinancialTransactionModel> createTransaction(
    FinancialTransactionModel entry, {String? actorUserId, String? actorRole}
  ) async {
    final FinancialTransactionModel local = await db.saveTransactionOffline(entry, actorUserId: actorUserId, actorRole: actorRole);
    _notifyPendingChanged();
    return local;
  }

  // Compat pour tests existants.
  Future<FinancialTransactionModel> recordTransaction(FinancialTransactionModel entry) =>
      createTransaction(entry);

  Future<void> softDeleteDonation(
    String id, {
    String? actorUserId,
    String? actorRole,
  }) async {
    await db.softDeleteDonation(
      id,
      actorUserId: actorUserId,
      actorRole: actorRole,
    );
    _notifyPendingChanged();
  }

  Future<void> softDeleteTransaction(
    String id, {
    String? actorUserId,
    String? actorRole,
  }) async {
    await db.softDeleteTransaction(
      id,
      actorUserId: actorUserId,
      actorRole: actorRole,
    );
    _notifyPendingChanged();
  }

  Future<void> applyServerConfirmation({required String donationId, String? receiptNumber}) async {
    await db.applyServerConfirmation(donationId: donationId, receiptNumber: receiptNumber);
    _notifyPendingChanged();
  }

  Future<List<DonationModel>> visibleDonations([Object? userOrNull]) {
    final user = userOrNull is UserModel ? userOrNull : null;
    if (canViewTreasury(user?.role)) return fetchDonations();
    final memberId = user?.memberId;
    if (memberId == null || memberId.isEmpty) return Future.value(const <DonationModel>[]);
    return fetchDonations(donorId: memberId);
  }

  Future<List<FinancialTransactionModel>> visibleTransactions([Object? userOrNull]) {
    final user = userOrNull is UserModel ? userOrNull : null;
    if (canViewTreasury(user?.role)) return fetchTransactions();
    return Future.value(const <FinancialTransactionModel>[]);
  }
}

final Provider<FinanceRepository> financeRepositoryProvider = Provider<FinanceRepository>((ref) {
  return FinanceRepository(
    db: ref.watch(appDatabaseProvider),
    onPendingSyncChanged: () => ref.invalidate(treasurySummaryProvider),
  );
});

class DonationsNotifier extends AsyncNotifier<List<DonationModel>> {
  @override
  Future<List<DonationModel>> build() async {
    final UserModel? user = ref.watch(authProvider).user;
    final FinanceRepository repository = ref.watch(financeRepositoryProvider);
    if (canViewTreasury(user?.role)) {
      return repository.fetchDonations();
    }
    final String? memberId = user?.memberId;
    if (memberId == null || memberId.isEmpty) return const <DonationModel>[];
    return repository.fetchDonations(donorId: memberId);
  }

  Future<void> refresh() async {
    state = const AsyncLoading<List<DonationModel>>();
    state = await AsyncValue.guard(build);
  }

  Future<void> softDeleteDonation(String donationId) async {
    final user = ref.read(authProvider).user;
    if (!canSoftDeleteDonation(user?.role)) throw StateError('access_denied');
    await ref.read(appDatabaseProvider).softDeleteDonation(donationId, actorUserId: user?.id, actorRole: user?.role.value);
    ref.invalidate(treasurySummaryProvider);
    await refresh();
  }

  Future<void> restoreDonation(String donationId) async {
    final user = ref.read(authProvider).user;
    if (!canSoftDeleteDonation(user?.role)) throw StateError('access_denied');
    await ref.read(appDatabaseProvider).restoreEntity('donation', donationId,
        actorUserId: user?.id, actorRole: user?.role.value);
    ref.invalidate(treasurySummaryProvider);
    await refresh();
  }

  Future<void> updateDonation(DonationModel donation) async {
    final user = ref.read(authProvider).user;
    if (!canEditDonation(user?.role)) throw StateError('access_denied');
    await ref.read(appDatabaseProvider).updateDonationOffline(donation,
        actorUserId: user?.id, actorRole: user?.role.value);
    ref.invalidate(treasurySummaryProvider);
    await refresh();
  }

  /// [donorId] et [donorName] désignent un autre donateur que l'utilisateur ;
  /// seule la trésorerie peut les renseigner.
  Future<DonationModel> createDonation({
    required double amount,
    required CurrencyCode currency,
    required DonationType type,
    required bool isAnonymous,
    String? donorId,
    String? donorName,
    PaymentMethod? paymentMethod,
    String? notes,
    DateTime? createdAt,
  }) async {
    final UserModel? user = ref.read(authProvider).user;
    if (!canCreateDonation(user?.role)) {
      throw StateError('access_denied');
    }
    final bool forOther = donorId != null || donorName != null;
    if (forOther && !canEditDonation(user?.role)) {
      throw StateError('access_denied');
    }
    final DateTime now = (createdAt ?? DateTime.now()).toUtc();
    final DonationModel donation = DonationModel(
      id: newUuid(),
      donorId: isAnonymous ? null : (forOther ? donorId : user?.memberId),
      donorName: isAnonymous ? null : donorName,
      paymentMethod: paymentMethod,
      amount: amount,
      currency: currency,
      type: type,
      status: DonationStatus.initie,
      notes: notes,
      createdAt: now,
      isSynced: false,
    );
    final FinanceRepository repository = ref.read(financeRepositoryProvider);
    final DonationModel saved = await repository.createDonation(donation, actorUserId: user?.id, actorRole: user?.role.value);
    ref.invalidate(treasurySummaryProvider);
    await refresh();
    return saved;
  }
}

final donationsProvider =
    AsyncNotifierProvider<DonationsNotifier, List<DonationModel>>(
  DonationsNotifier.new,
);

class FinancialTransactionsNotifier
    extends AsyncNotifier<List<FinancialTransactionModel>> {
  @override
  Future<List<FinancialTransactionModel>> build() async {
    final UserModel? user = ref.watch(authProvider).user;
    if (!canViewTreasury(user?.role)) {
      return const <FinancialTransactionModel>[];
    }
    final FinanceRepository repository = ref.watch(financeRepositoryProvider);
    return repository.fetchTransactions();
  }

  Future<void> refresh() async {
    state = const AsyncLoading<List<FinancialTransactionModel>>();
    state = await AsyncValue.guard(build);
  }

  Future<void> softDeleteTransaction(String id) async {
    final user = ref.read(authProvider).user;
    if (!canSoftDeleteTransaction(user?.role)) throw StateError('access_denied');
    await ref.read(appDatabaseProvider).softDeleteTransaction(id, actorUserId: user?.id, actorRole: user?.role.value);
    ref.invalidate(treasurySummaryProvider);
    await refresh();
  }

  Future<void> restoreTransaction(String id) async {
    final user = ref.read(authProvider).user;
    if (!canSoftDeleteTransaction(user?.role)) throw StateError('access_denied');
    await ref.read(appDatabaseProvider).restoreEntity('transaction', id,
        actorUserId: user?.id, actorRole: user?.role.value);
    ref.invalidate(treasurySummaryProvider);
    await refresh();
  }

  Future<void> updateEntry(FinancialTransactionModel entry) async {
    final user = ref.read(authProvider).user;
    if (!canRecordAccountingEntry(user?.role)) throw StateError('access_denied');
    await ref.read(appDatabaseProvider).updateTransactionOffline(entry,
        actorUserId: user?.id, actorRole: user?.role.value);
    ref.invalidate(treasurySummaryProvider);
    await refresh();
  }

  Future<FinancialTransactionModel> recordEntry({
    required TransactionDirection direction,
    required String category,
    required double amount,
    required CurrencyCode currency,
    required String description,
    String? reference,
    String? sourceDonationId,
    String? departmentId,
    String? projectLabel,
    DateTime? createdAt,
  }) async {
    final UserModel? user = ref.read(authProvider).user;
    if (!canRecordAccountingEntry(user?.role)) {
      throw StateError('access_denied');
    }
    final DateTime now = (createdAt ?? DateTime.now()).toUtc();
    final FinancialTransactionModel entry = FinancialTransactionModel(
      id: newUuid(),
      direction: direction,
      category: category.trim(),
      amount: amount,
      currency: currency,
      description: description.trim(),
      reference: (reference ?? '').trim().isEmpty ? null : reference!.trim(),
      sourceDonationId: (sourceDonationId ?? '').trim().isEmpty ? null : sourceDonationId!.trim(),
      departmentId: (departmentId ?? '').trim().isEmpty ? null : departmentId!.trim(),
      projectLabel: (projectLabel ?? '').trim().isEmpty ? null : projectLabel!.trim(),
      recordedByUserId: user?.id ?? 'unknown',
      createdAt: now,
      isSynced: false,
    );
    final FinanceRepository repository = ref.read(financeRepositoryProvider);
    final FinancialTransactionModel saved = await repository.createTransaction(entry, actorUserId: user?.id, actorRole: user?.role.value);
    ref.invalidate(treasurySummaryProvider);
    await refresh();
    return saved;
  }
}

final transactionsProvider = AsyncNotifierProvider<FinancialTransactionsNotifier,
    List<FinancialTransactionModel>>(FinancialTransactionsNotifier.new);

final deletedDonationsProvider = FutureProvider<List<DonationModel>>((ref) async {
  if (!canSoftDeleteDonation(ref.watch(authProvider).user?.role)) {
    return const <DonationModel>[];
  }
  ref.watch(databaseChangesProvider);
  return ref.watch(appDatabaseProvider).getDeletedDonations();
});

final deletedTransactionsProvider =
    FutureProvider<List<FinancialTransactionModel>>((ref) async {
  if (!canSoftDeleteTransaction(ref.watch(authProvider).user?.role)) {
    return const <FinancialTransactionModel>[];
  }
  ref.watch(databaseChangesProvider);
  return ref.watch(appDatabaseProvider).getDeletedTransactions();
});

/// Masque les montants à l'écran (discrétion en public).
class AmountsHiddenNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() => state = !state;
}

final amountsHiddenProvider =
    NotifierProvider<AmountsHiddenNotifier, bool>(AmountsHiddenNotifier.new);

/// Dons confirmés non encore encaissés, proposés dans le formulaire
/// d'opération pour rattacher une entrée sans double comptage.
final FutureProvider<List<DonationModel>> linkableDonationsProvider =
    FutureProvider<List<DonationModel>>((ref) async {
  final UserModel? user = ref.watch(authProvider).user;
  if (!canRecordAccountingEntry(user?.role)) {
    return const <DonationModel>[];
  }
  ref.watch(transactionsProvider);
  return ref.watch(financeRepositoryProvider).fetchLinkableDonations();
});

final FutureProvider<TreasurySummary> treasurySummaryProvider = FutureProvider<TreasurySummary>((ref) async {
  final UserModel? user = ref.watch(authProvider).user;
  if (!canViewTreasury(user?.role)) {
    return const TreasurySummary();
  }
  ref.watch(donationsProvider);
  ref.watch(transactionsProvider);
  final FinanceRepository repository = ref.watch(financeRepositoryProvider);
  return repository.computeTreasurySummary();
});
