const int kAnonymityThreshold = 5;

class AggregatedValue {
  const AggregatedValue._({this.value, required this.isSuppressed});

  final num? value;
  final bool isSuppressed;

  const AggregatedValue.value(num v) : this._(value: v, isSuppressed: false);
  const AggregatedValue.suppressed() : this._(value: null, isSuppressed: true);

  /// Agrégat global (aucun identifiant ni champ nominatif) : affiché dès le
  /// premier enregistrement afin que les indicateurs restent exploitables.
  const AggregatedValue.global(num v) : this._(value: v, isSuppressed: false);

  static AggregatedValue fromCount(int count) {
    if (count < kAnonymityThreshold) return const AggregatedValue.suppressed();
    return AggregatedValue.value(count);
  }

  static AggregatedValue fromAmount(double amount, {required int sampleSize}) {
    if (sampleSize < kAnonymityThreshold) return const AggregatedValue.suppressed();
    return AggregatedValue.value(amount);
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'value': value,
        'is_suppressed': isSuppressed,
      };
}

class CurrencyAggregates {
  const CurrencyAggregates({
    required this.entries,
    required this.exits,
    required this.balance,
    required this.confirmedNotCashed,
  });

  final AggregatedValue entries;
  final AggregatedValue exits;
  final AggregatedValue balance;
  final AggregatedValue confirmedNotCashed;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'entries': entries.toJson(),
        'exits': exits.toJson(),
        'balance': balance.toJson(),
        'confirmed_not_cashed': confirmedNotCashed.toJson(),
      };
}

class DepartmentAggregate {
  const DepartmentAggregate({
    required this.activeCount,
    required this.archivedCount,
    required this.withoutLeaderCount,
  });
  final int activeCount;
  final int archivedCount;
  final int withoutLeaderCount;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'active_count': activeCount,
        'archived_count': archivedCount,
        'without_leader_count': withoutLeaderCount,
      };
}

class GlobalOverview {
  const GlobalOverview({
    required this.totalMembers,
    required this.membersByStatus,
    required this.departments,
    required this.usd,
    required this.cdf,
    required this.donationsCount,
    required this.transactionsCount,
    required this.pendingSyncCount,
  });

  final AggregatedValue totalMembers;
  final Map<String, AggregatedValue> membersByStatus; // status -> count aggregate
  final DepartmentAggregate departments;
  final CurrencyAggregates usd;
  final CurrencyAggregates cdf;
  final AggregatedValue donationsCount;
  final AggregatedValue transactionsCount;
  final int pendingSyncCount;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'total_members': totalMembers.toJson(),
        'members_by_status': membersByStatus.map((k, v) => MapEntry(k, v.toJson())),
        'departments': departments.toJson(),
        'usd': usd.toJson(),
        'cdf': cdf.toJson(),
        'donations_count': donationsCount.toJson(),
        'transactions_count': transactionsCount.toJson(),
        'pending_sync_count': pendingSyncCount,
      };
}
