import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:man_digital/core/database/app_database.dart';
import 'package:man_digital/core/network/authed_dio_provider.dart';
import 'package:man_digital/core/sync/sync_store.dart';
import 'package:man_digital/features/admin/screens/admin_families_screen.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/features/departments/providers/departments_provider.dart';
import 'package:man_digital/features/finance/providers/finance_provider.dart';
import 'package:man_digital/features/members/providers/members_provider.dart';

class SyncStatus {
  const SyncStatus({
    this.isRunning = false,
    this.lastRunFailed = false,
    this.rejections = const <String>[],
  });

  final bool isRunning;

  /// Serveur injoignable au dernier essai : les écritures restent en file.
  final bool lastRunFailed;

  /// Motifs des écritures refusées par le serveur, à corriger par l'utilisateur.
  final List<String> rejections;
}

/// Envoie la file locale et récupère les changements du serveur.
///
/// Se déclenche à la connexion, à chaque nouvelle écriture locale, puis
/// régulièrement pour rattraper les coupures de réseau.
class SyncController extends Notifier<SyncStatus> {
  static const Duration _retryInterval = Duration(minutes: 1);

  /// Sans écriture en attente, limite les appels pour économiser le forfait.
  static const Duration _idlePullInterval = Duration(minutes: 15);

  /// Nombre de fiches par envoi (le serveur accepte 500 opérations).
  static const int _batchSize = 200;

  Timer? _timer;
  StreamSubscription<int?>? _queueSubscription;
  Future<void>? _current;
  bool _runAgain = false;

  /// Dernière écriture locale jamais tentée, `null` si tout a été envoyé.
  int? _newestUnsent;
  int _newestSeen = 0;
  DateTime? _lastSuccess;

  @override
  SyncStatus build() {
    ref.onDispose(_stop);
    final String? userId = ref.watch(
      authProvider.select((AuthState s) => s.isOnline ? s.user?.id : null),
    );
    _stop();
    if (userId != null) _start();
    return const SyncStatus();
  }

  void _start() {
    _lastSuccess = null;
    _queueSubscription =
        ref.read(appDatabaseProvider).watchNewestUnsent().listen((int? newest) {
      _newestUnsent = newest;
      if (newest == null || newest <= _newestSeen) return;
      _newestSeen = newest;
      sync();
    });
    _timer = Timer.periodic(_retryInterval, (_) {
      final DateTime? last = _lastSuccess;
      if (_newestUnsent != null ||
          last == null ||
          DateTime.now().difference(last) >= _idlePullInterval) {
        sync();
      }
    });
    Future<void>.microtask(sync);
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
    _queueSubscription?.cancel();
    _queueSubscription = null;
    _newestUnsent = null;
    _newestSeen = 0;
  }

  /// Un seul envoi à la fois ; un appel pendant un envoi en programme un autre.
  Future<void> sync() {
    _runAgain = true;
    return _current ??= _loop();
  }

  Future<void> _loop() async {
    // Laisse `_current` être affecté avant le premier tour.
    await Future<void>.value();
    try {
      while (_runAgain) {
        _runAgain = false;
        if (!await _syncOnce()) return;
      }
    } finally {
      _current = null;
    }
  }

  /// Renvoie `false` si la synchronisation n'a pas pu aboutir.
  Future<bool> _syncOnce() async {
    if (!ref.mounted || !ref.read(authProvider).isOnline) return false;
    state = SyncStatus(isRunning: true, rejections: state.rejections);
    bool failed = false;
    try {
      // Une fiche refusée peut dépendre d'une autre envoyée plus loin.
      while (await _runOnce()) {}
      _lastSuccess = DateTime.now();
    } on DioException {
      failed = true;
    }
    if (!ref.mounted) return false;
    final List<String> rejections =
        await ref.read(appDatabaseProvider).rejectionReasons();
    if (!ref.mounted) return false;
    state = SyncStatus(lastRunFailed: failed, rejections: rejections);
    _refreshScreens();
    return !failed;
  }

  /// Renvoie `true` si un nouvel essai peut débloquer des fiches refusées.
  Future<bool> _runOnce() async {
    final AppDatabase db = ref.read(appDatabaseProvider);
    final AuthState auth = ref.read(authProvider);
    // Un changement de rôle change les fiches visibles : tout est relu.
    final String userKey = '${auth.user!.id}:${auth.user!.role.value}';
    final String? lastSyncAt = await db.lastSyncAt(userKey);
    final List<PendingEntity> pending = await db.pendingEntities();

    int applied = 0;
    int rejected = 0;
    int start = 0;
    late Map<String, dynamic> response;
    do {
      final List<PendingEntity> batch =
          pending.skip(start).take(_batchSize).toList();
      start += _batchSize;
      response = await _post(<String, dynamic>{
        'last_sync_at': lastSyncAt,
        'operations': <Map<String, dynamic>>[
          for (int i = 0; i < batch.length; i++)
            for (final String operation in batch[i].operations)
              <String, dynamic>{
                'op_id': '$i',
                'entity_type': batch[i].entityType,
                'entity_id': batch[i].entityId,
                'operation': operation,
                'payload': operation == 'soft_delete'
                    ? const <String, dynamic>{}
                    : batch[i].payload,
              },
        ],
      });
      // Après création puis suppression, le dernier résultat fait foi.
      final Map<int, Map<String, dynamic>> results =
          <int, Map<String, dynamic>>{
        for (final Map<String, dynamic> result
            in (response['results'] as List<dynamic>)
                .cast<Map<String, dynamic>>())
          int.parse(result['op_id'] as String): result,
      };
      for (final MapEntry<int, Map<String, dynamic>> entry
          in results.entries) {
        final PendingEntity entity = batch[entry.key];
        if (entry.value['status'] == 'rejected') {
          rejected++;
          await db.rejectPending(entity, entry.value['detail'] as String);
        } else {
          applied++;
          await db.completePending(entity);
        }
      }
    } while (start < pending.length);

    final bool complete = await db.applyServerChanges(
      response['changes'] as Map<String, dynamic>,
    );
    // Une fiche ignorée devra être relue : la date de référence n'avance pas.
    if (complete || lastSyncAt == null) {
      await db.saveLastSyncAt(userKey, response['server_time'] as String);
    }
    return applied > 0 && rejected > 0;
  }

  Future<Map<String, dynamic>> _post(Map<String, dynamic> body) async {
    try {
      return await _send(body);
    } on DioException catch (e) {
      if (e.response?.statusCode != 401) rethrow;
      final bool renewed =
          await ref.read(authProvider.notifier).refreshSession();
      if (!renewed) rethrow;
      return _send(body);
    }
  }

  Future<Map<String, dynamic>> _send(Map<String, dynamic> body) async {
    final Response<Map<String, dynamic>> response = await ref
        .read(authedDioProvider)
        .post<Map<String, dynamic>>('/sync', data: body);
    return response.data!;
  }

  void _refreshScreens() {
    ref.invalidate(membersListProvider);
    ref.invalidate(familiesProvider);
    ref.invalidate(departmentsProvider);
    ref.invalidate(archivedDepartmentsProvider);
    ref.invalidate(donationsProvider);
    ref.invalidate(transactionsProvider);
    ref.invalidate(treasurySummaryProvider);
    ref.invalidate(pendingSyncCountProvider);
  }
}

final syncControllerProvider =
    NotifierProvider<SyncController, SyncStatus>(SyncController.new);
