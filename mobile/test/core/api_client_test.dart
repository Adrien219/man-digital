import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:man_digital/core/network/api_client.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Serveur factice : `/auth/login` et `/admin/me` répondent, le reste est absent.
class _Server implements HttpClientAdapter {
  final List<Uri> requested = <Uri>[];
  final List<Object?> bodies = <Object?>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requested.add(options.uri);
    bodies.add(options.data);
    final Map<String, (int, Map<String, dynamic>)> routes =
        <String, (int, Map<String, dynamic>)>{
          '/api/v1/auth/login': (
            200,
            <String, dynamic>{
              'access_token': 'acces',
              'refresh_token': 'renouv',
            },
          ),
          '/api/v1/admin/me': (
            200,
            <String, dynamic>{
              'id': 'u1',
              'phone_number': '+243810000000',
              'role': 'super_admin',
              'member_id': null,
              'is_active': true,
            },
          ),
        };
    final (int status, Map<String, dynamic> body) =
        routes[options.uri.path] ??
        (404, <String, dynamic>{'detail': 'Not Found'});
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

/// Adaptateur qui simule un serveur éteint.
class _Offline implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    throw DioException.connectionError(
      requestOptions: options,
      reason: 'Connection refused',
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  group('resolveApiBaseUrl', () {
    test("l'adresse imposée au build est prioritaire", () {
      expect(
        resolveApiBaseUrl(
          defined: 'http://192.168.1.20:8000/api/v1',
          isWeb: true,
        ),
        'http://192.168.1.20:8000/api/v1',
      );
    });

    test("web : vise l'API sur la machine qui sert la page", () {
      expect(
        resolveApiBaseUrl(
          defined: '',
          isWeb: true,
          pageUri: Uri.parse('http://localhost:5000/#/connexion'),
        ),
        'http://localhost:8000/api/v1',
      );
      expect(
        resolveApiBaseUrl(
          defined: '',
          isWeb: true,
          pageUri: Uri.parse('http://192.168.1.20:53017/'),
        ),
        'http://192.168.1.20:8000/api/v1',
      );
    });

    test("émulateur Android : vise l'hôte en 10.0.2.2", () {
      expect(
        resolveApiBaseUrl(
          defined: '',
          isWeb: false,
          platform: TargetPlatform.android,
        ),
        'http://10.0.2.2:8000/api/v1',
      );
    });

    test("bureau : vise localhost", () {
      expect(
        resolveApiBaseUrl(
          defined: '',
          isWeb: false,
          platform: TargetPlatform.windows,
        ),
        'http://localhost:8000/api/v1',
      );
    });

    test("ne renvoie jamais d'adresse vide", () {
      for (final TargetPlatform platform in TargetPlatform.values) {
        expect(
          resolveApiBaseUrl(defined: '', isWeb: false, platform: platform),
          isNotEmpty,
        );
      }
    });
  });

  test("la connexion appelle bien /api/v1/auth/login du serveur", () async {
    final _Server server = _Server();
    final Dio dio = Dio(
      BaseOptions(baseUrl: resolveApiBaseUrl(defined: '', isWeb: false)),
    )..httpClientAdapter = server;
    final ProviderContainer container = ProviderContainer(
      overrides: [dioProvider.overrideWithValue(dio)],
    );
    addTearDown(container.dispose);

    final bool ok = await container
        .read(authProvider.notifier)
        .login(phoneNumber: '+243810000000', password: 'secret');

    expect(ok, isTrue);
    expect(container.read(authProvider).isOnline, isTrue);
    expect(server.requested.first.path, '/api/v1/auth/login');
  });

  test('un numéro saisi avec le 0 est envoyé au format du serveur', () async {
    final _Server server = _Server();
    final Dio dio = Dio(BaseOptions(baseUrl: 'http://localhost:8000/api/v1'))
      ..httpClientAdapter = server;
    final ProviderContainer container = ProviderContainer(
      overrides: [dioProvider.overrideWithValue(dio)],
    );
    addTearDown(container.dispose);

    final bool ok = await container
        .read(authProvider.notifier)
        .login(phoneNumber: '+2430810000000', password: 'secret');

    expect(ok, isTrue);
    expect(
      (server.bodies.first as Map<String, dynamic>)['phone_number'],
      '+243810000000',
    );
  });

  test('serveur éteint : le message le dit clairement', () async {
    final Dio dio = Dio(BaseOptions(baseUrl: 'http://localhost:8000/api/v1'))
      ..httpClientAdapter = _Offline();
    final ProviderContainer container = ProviderContainer(
      overrides: [dioProvider.overrideWithValue(dio)],
    );
    addTearDown(container.dispose);

    final bool ok = await container
        .read(authProvider.notifier)
        .login(phoneNumber: '+243810000000', password: 'secret');

    expect(ok, isFalse);
    expect(
      container.read(authProvider).errorMessage,
      contains('Serveur injoignable'),
    );
  });
}
