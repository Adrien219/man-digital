import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:man_digital/core/network/authed_dio_provider.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';

/// Appels au serveur au nom de l'utilisateur connecté.
class AuthedApi {
  const AuthedApi(this._ref);

  final Ref _ref;

  /// Exécute la requête ; si le jeton a expiré, le renouvelle et réessaie.
  Future<Response<T>> send<T>(
    Future<Response<T>> Function(Dio dio) request,
  ) async {
    try {
      return await request(_ref.read(authedDioProvider));
    } on DioException catch (e) {
      if (e.response?.statusCode != 401) rethrow;
      final bool renewed =
          await _ref.read(authProvider.notifier).refreshSession();
      if (!renewed) rethrow;
      return request(_ref.read(authedDioProvider));
    }
  }
}

final Provider<AuthedApi> authedApiProvider =
    Provider<AuthedApi>(AuthedApi.new);

/// Message du serveur (`{"detail": "…"}`), ou `null` s'il n'y en a pas.
String? serverMessage(Object error) {
  if (error is! DioException) return null;
  final Object? data = error.response?.data;
  final Object? detail = data is Map ? data['detail'] : null;
  return detail is String ? detail : null;
}
