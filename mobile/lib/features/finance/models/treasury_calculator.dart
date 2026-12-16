import 'package:man_digital/features/finance/models/donation_model.dart';
import 'package:man_digital/features/finance/models/financial_transaction_model.dart';

/// Source unique de vérité pour les calculs de trésorerie.
/// Règle: pas de double comptage don confirmé + encaissement lié.
class TreasuryCalculator {
  const TreasuryCalculator._();

  static double round2(double value) => (value * 100).roundToDouble() / 100;

  static TreasurySummaryByCurrency compute({
    required List<DonationModel> donations,
    required List<FinancialTransactionModel> transactions,
  }) {
    final activeDonations = donations.where((d) => !d.isDeleted).toList(growable: false);
    final activeTransactions =
        transactions.where((t) => !t.isDeleted).toList(growable: false);

    final confirmed = activeDonations
        .where((d) => d.status == DonationStatus.confirme)
        .toList(growable: false);

    // Dons confirmes ayant au moins une transaction entree active liee.
    final linkedDonationIds = <String>{};
    for (final tx in activeTransactions) {
      if (tx.direction != TransactionDirection.entree) continue;
      final sourceId = tx.sourceDonationId;
      if (sourceId == null || sourceId.isEmpty) continue;
      if (confirmed.any((d) => d.id == sourceId)) {
        linkedDonationIds.add(sourceId);
      }
    }

    double confirmedNotCashedUsd = 0;
    double confirmedNotCashedCdf = 0;
    double confirmedCashedUsd = 0;
    double confirmedCashedCdf = 0;
    for (final d in confirmed) {
      final isCashed = linkedDonationIds.contains(d.id);
      if (d.currency == CurrencyCode.usd) {
        if (isCashed) {
          confirmedCashedUsd += d.amount;
        } else {
          confirmedNotCashedUsd += d.amount;
        }
      } else {
        if (isCashed) {
          confirmedCashedCdf += d.amount;
        } else {
          confirmedNotCashedCdf += d.amount;
        }
      }
    }

    double manualEntriesUsd = 0;
    double manualEntriesCdf = 0;
    double exitsUsd = 0;
    double exitsCdf = 0;
    for (final tx in activeTransactions) {
      if (tx.direction == TransactionDirection.sortie) {
        if (tx.currency == CurrencyCode.usd) {
          exitsUsd += tx.amount;
        } else {
          exitsCdf += tx.amount;
        }
        continue;
      }
      // entree
      final sourceId = tx.sourceDonationId;
      final isLinkedToConfirmed =
          sourceId != null && sourceId.isNotEmpty && linkedDonationIds.contains(sourceId);
      if (isLinkedToConfirmed) {
        continue; // compte via le don confirme (source de verite), pas double comptage
      }
      if (tx.currency == CurrencyCode.usd) {
        manualEntriesUsd += tx.amount;
      } else {
        manualEntriesCdf += tx.amount;
      }
    }

    // entrees = entreesManuelles + total dons confirmes (encaisses ou non), une seule fois.
    // = manualEntries + confirmedNotCashed + confirmedCashed
    return TreasurySummaryByCurrency(
      usd: CurrencyTreasurySummary(
        confirmedNotCashed: round2(confirmedNotCashedUsd),
        confirmedCashed: round2(confirmedCashedUsd),
        manualEntries: round2(manualEntriesUsd),
        exits: round2(exitsUsd),
      ),
      cdf: CurrencyTreasurySummary(
        confirmedNotCashed: round2(confirmedNotCashedCdf),
        confirmedCashed: round2(confirmedCashedCdf),
        manualEntries: round2(manualEntriesCdf),
        exits: round2(exitsCdf),
      ),
      confirmedDonationsCount: confirmed.length,
      transactionsCount: activeTransactions.length,
      donationsCount: activeDonations.length,
    );
  }
}

class CurrencyTreasurySummary {
  const CurrencyTreasurySummary({
    required this.confirmedNotCashed,
    required this.confirmedCashed,
    required this.manualEntries,
    required this.exits,
  });

  final double confirmedNotCashed;
  final double confirmedCashed;
  final double manualEntries;
  final double exits;

  double get entries => TreasuryCalculator.round2(manualEntries + confirmedNotCashed + confirmedCashed);
  double get balance => TreasuryCalculator.round2(entries - exits);
}

class TreasurySummaryByCurrency {
  const TreasurySummaryByCurrency({
    required this.usd,
    required this.cdf,
    required this.confirmedDonationsCount,
    required this.transactionsCount,
    required this.donationsCount,
  });

  final CurrencyTreasurySummary usd;
  final CurrencyTreasurySummary cdf;
  final int confirmedDonationsCount;
  final int transactionsCount;
  final int donationsCount;
}
