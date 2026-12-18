import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Adresse de l'API imposée au build, par exemple pour un téléphone réel :
/// --dart-define=API_BASE_URL=http://192.168.1.20:8000/api/v1
const String kApiBaseUrl = String.fromEnvironment('API_BASE_URL');

/// Port publié par docker compose pour l'API.
const int kApiPort = 8000;

/// Adresse de l'API à utiliser.
///
/// Sans `--dart-define=API_BASE_URL`, l'application vise le serveur local :
/// - web : la machine qui sert la page, sur le port de l'API ;
/// - émulateur Android : l'hôte, joignable en 10.0.2.2 ;
/// - autres plateformes : localhost.
String resolveApiBaseUrl({
  String defined = kApiBaseUrl,
  bool isWeb = kIsWeb,
  Uri? pageUri,
  TargetPlatform? platform,
}) {
  if (defined.trim().isNotEmpty) return defined.trim();
  if (isWeb) {
    final Uri page = pageUri ?? Uri.base;
    final String scheme = page.scheme == 'https' ? 'https' : 'http';
    final String host = page.host.isEmpty ? 'localhost' : page.host;
    return Uri(
      scheme: scheme,
      host: host,
      port: kApiPort,
      path: '/api/v1',
    ).toString();
  }
  if ((platform ?? defaultTargetPlatform) == TargetPlatform.android) {
    return 'http://10.0.2.2:$kApiPort/api/v1';
  }
  return 'http://localhost:$kApiPort/api/v1';
}

final dioProvider = Provider<Dio>((ref) {
  return Dio(
    BaseOptions(
      baseUrl: resolveApiBaseUrl(),
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
      headers: <String, Object?>{'Content-Type': 'application/json'},
    ),
  );
});
