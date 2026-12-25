import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart';
import 'package:man_digital/core/database/app_database.dart';
import 'package:man_digital/core/network/authed_api.dart';

/// Réponse lue sur le serveur, ou dans le cache local quand le réseau manque.
class Cached<T> {
  const Cached(this.data, {this.fetchedAt, this.fromCache = false});

  final T data;
  final DateTime? fetchedAt;
  final bool fromCache;
}

/// Résultat d'une création : envoyée tout de suite, ou mise en file hors ligne.
enum SubmitOutcome { sent, queued }

/// Le serveur n'a pas pu être joint (et non : il a refusé la demande).
bool isOffline(Object error) =>
    error is DioException &&
    (error.response == null ||
        error.type == DioExceptionType.connectionError ||
        error.type == DioExceptionType.connectionTimeout);

/// Accès réseau de la comptabilité, avec lecture hors ligne et file d'envoi.
class AccountingRepository {
  AccountingRepository({required this.db, required this.api});

  static const String base = '/comptabilite';

  final AppDatabase db;
  final AuthedApi api;

  String _cacheKey(String path, Map<String, dynamic>? query) =>
      query == null || query.isEmpty
      ? path
      : '$path?${Uri(queryParameters: {for (final MapEntry<String, dynamic> e in query.entries) e.key: '${e.value}'}).query}';

  /// Lit [path] sur le serveur et garde la réponse ; sans réseau, rend la copie.
  Future<Cached<Object?>> fetch(
    String path, {
    Map<String, dynamic>? query,
  }) async {
    final String key = _cacheKey(path, query);
    try {
      final Response<Object?> response = await api.send(
        (Dio dio) => dio.get<Object?>('$base$path', queryParameters: query),
      );
      final DateTime now = DateTime.now();
      await db
          .into(db.apiCacheTable)
          .insertOnConflictUpdate(
            ApiCacheTableCompanion.insert(
              cacheKey: key,
              body: jsonEncode(response.data),
              fetchedAt: now,
            ),
          );
      return Cached<Object?>(response.data, fetchedAt: now);
    } catch (error) {
      if (!isOffline(error)) rethrow;
      final ApiCacheTableData? row = await (db.select(
        db.apiCacheTable,
      )..where((t) => t.cacheKey.equals(key))).getSingleOrNull();
      if (row == null) rethrow;
      return Cached<Object?>(
        jsonDecode(row.body),
        fetchedAt: row.fetchedAt,
        fromCache: true,
      );
    }
  }

  Future<List<Map<String, dynamic>>> fetchList(
    String path, {
    Map<String, dynamic>? query,
  }) async {
    final Cached<Object?> result = await fetch(path, query: query);
    return (result.data as List<Object?>? ?? <Object?>[])
        .whereType<Map<String, dynamic>>()
        .toList(growable: false);
  }

  /// Action qui exige le serveur (approbation, paiement, clôture…).
  Future<Map<String, dynamic>> post(
    String path,
    Map<String, dynamic> body,
  ) async {
    final Response<Map<String, dynamic>> response = await api.send(
      (Dio dio) => dio.post<Map<String, dynamic>>('$base$path', data: body),
    );
    return response.data ?? <String, dynamic>{};
  }

  /// Modification qui exige le serveur (renommer, activer, désactiver).
  Future<Map<String, dynamic>> patch(
    String path,
    Map<String, dynamic> body,
  ) async {
    final Response<Map<String, dynamic>> response = await api.send(
      (Dio dio) => dio.patch<Map<String, dynamic>>('$base$path', data: body),
    );
    return response.data ?? <String, dynamic>{};
  }

  /// Création rejouable : sans réseau, elle part dans la file locale.
  /// [body] doit porter un `id` généré sur l'appareil.
  Future<SubmitOutcome> submit(
    String path,
    Map<String, dynamic> body, {
    required String label,
  }) async {
    try {
      await post(path, body);
      return SubmitOutcome.sent;
    } catch (error) {
      if (!isOffline(error)) rethrow;
      await db
          .into(db.accountingOutboxTable)
          .insertOnConflictUpdate(
            AccountingOutboxTableCompanion.insert(
              id: body['id'] as String,
              path: path,
              body: jsonEncode(body),
              label: label,
              createdAt: DateTime.now(),
            ),
          );
      return SubmitOutcome.queued;
    }
  }

  Stream<List<AccountingOutboxTableData>> watchOutbox() =>
      (db.select(db.accountingOutboxTable)
            ..orderBy(<OrderClauseGenerator<$AccountingOutboxTableTable>>[
              (t) => OrderingTerm(expression: t.createdAt),
            ]))
          .watch();

  /// Envoie la file dans l'ordre ; s'arrête dès que le réseau manque.
  /// Rend le nombre d'éléments envoyés.
  Future<int> flushOutbox() async {
    final List<AccountingOutboxTableData> items =
        await (db.select(db.accountingOutboxTable)
              ..where((t) => t.lastError.isNull())
              ..orderBy(<OrderClauseGenerator<$AccountingOutboxTableTable>>[
                (t) => OrderingTerm(expression: t.createdAt),
              ]))
            .get();
    int sent = 0;
    for (final AccountingOutboxTableData item in items) {
      try {
        await post(item.path, jsonDecode(item.body) as Map<String, dynamic>);
        await discard(item.id);
        sent++;
      } catch (error) {
        if (isOffline(error)) break;
        await (db.update(
          db.accountingOutboxTable,
        )..where((t) => t.id.equals(item.id))).write(
          AccountingOutboxTableCompanion(
            lastError: Value<String?>(serverMessage(error) ?? '$error'),
          ),
        );
      }
    }
    return sent;
  }

  Future<void> discard(String id) =>
      (db.delete(db.accountingOutboxTable)..where((t) => t.id.equals(id))).go();
}
