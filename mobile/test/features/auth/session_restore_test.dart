import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:man_digital/core/network/api_client.dart';
import 'package:man_digital/features/auth/models/user_model.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Serveur factice : renvoie la réponse prévue pour chaque chemin.
class _Server implements HttpClientAdapter {
  _Server(this.responses);

  final Map<String, (int, Map<String, dynamic>)> responses;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final (int status, Map<String, dynamic> body) =
        responses[options.path] ?? (404, <String, dynamic>{});
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: <String, List<String>>{
        'content-type': <String>['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

ProviderContainer _container(
  Map<String, (int, Map<String, dynamic>)> responses,
) {
  final Dio dio = Dio(BaseOptions(baseUrl: 'http://serveur.test/api/v1'))
    ..httpClientAdapter = _Server(responses);
  return ProviderContainer(overrides: [dioProvider.overrideWithValue(dio)]);
}

void main() {
  test('la session enregistrée est rouverte au lancement', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'auth.refresh_token': 'ancien',
    });
    final ProviderContainer container = _container(
      <String, (int, Map<String, dynamic>)>{
        '/auth/refresh': (
          200,
          <String, dynamic>{
            'access_token': 'acces',
            'refresh_token': 'nouveau',
          },
        ),
        '/admin/me': (
          200,
          <String, dynamic>{
            'id': 'u1',
            'phone_number': '+243810000001',
            'role': 'super_admin',
          },
        ),
      },
    );
    addTearDown(container.dispose);

    expect(
      await container.read(authProvider.notifier).restoreSession(),
      isTrue,
    );
    final AuthState state = container.read(authProvider);
    expect(state.isOnline, isTrue);
    expect(state.user!.role, UserRole.superAdmin);
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('auth.refresh_token'), 'nouveau');

    container.read(authProvider.notifier).logout();
    await Future<void>.delayed(Duration.zero);
    expect(prefs.getString('auth.refresh_token'), isNull);
  });

  test('un jeton refusé est oublié et personne n\'est connecté', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'auth.refresh_token': 'expire',
    });
    final ProviderContainer container = _container(
      <String, (int, Map<String, dynamic>)>{
        '/auth/refresh': (401, <String, dynamic>{'detail': 'Jeton invalide.'}),
      },
    );
    addTearDown(container.dispose);

    expect(
      await container.read(authProvider.notifier).restoreSession(),
      isFalse,
    );
    expect(container.read(authProvider).isAuthenticated, isFalse);
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('auth.refresh_token'), isNull);
  });
}
