import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:man_digital/core/network/api_client.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';

/// Fournit un Dio avec Authorization Bearer quand l'utilisateur est connecté.
final authedDioProvider = Provider<Dio>((ref) {
  final dio = ref.watch(dioProvider);
  final token = ref.watch(authProvider).accessToken;
  dio.options.headers['Authorization'] = token != null ? 'Bearer $token' : null;
  return dio;
});
