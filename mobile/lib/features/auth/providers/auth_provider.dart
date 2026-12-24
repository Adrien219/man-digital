import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:man_digital/core/network/api_client.dart';
import 'package:man_digital/core/utils/format.dart';
import 'package:man_digital/features/auth/models/user_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Clé du jeton de renouvellement conservé entre deux lancements.
const String _refreshTokenKey = 'auth.refresh_token';

/// Conserve (ou efface, si `null`) le jeton de renouvellement sur l'appareil.
Future<void> _storeRefreshToken(String? token) async {
  try {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    if (token == null) {
      await prefs.remove(_refreshTokenKey);
    } else {
      await prefs.setString(_refreshTokenKey, token);
    }
  } on Exception {
    // Stockage indisponible : la session ne survivra pas au redémarrage.
  }
}

final _phoneRegex = RegExp(r'^\+243[0-9]{9}$');

class AuthState {
  const AuthState({
    this.user,
    this.accessToken,
    this.refreshToken,
    this.isLoading = false,
    this.errorMessage,
  });

  final UserModel? user;
  final String? accessToken;
  final String? refreshToken;
  final bool isLoading;
  final String? errorMessage;

  bool get isAuthenticated => user != null && accessToken != null;

  /// Connecté au serveur (exclut la connexion locale de démonstration).
  bool get isOnline => isAuthenticated && accessToken != offlineToken;

  static const String offlineToken = 'offline-token';

  AuthState copyWith({
    UserModel? user,
    String? accessToken,
    String? refreshToken,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
    bool clearSession = false,
  }) {
    return AuthState(
      user: clearSession ? null : (user ?? this.user),
      accessToken: clearSession ? null : (accessToken ?? this.accessToken),
      refreshToken: clearSession ? null : (refreshToken ?? this.refreshToken),
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() => const AuthState();

  bool isValidPhone(String phone) => _phoneRegex.hasMatch(phone.trim());

  /// Connexion via API backend (/auth/login puis /admin/me).
  Future<bool> login({
    required String phoneNumber,
    required String password,
  }) async {
    final String? normalized = normalizePhone(phoneNumber);
    if (normalized == null) {
      state = state.copyWith(
        errorMessage: 'Numéro invalide : +243 suivi de 9 chiffres.',
      );
      return false;
    }
    if (password.isEmpty) {
      state = state.copyWith(errorMessage: 'Saisissez votre mot de passe.');
      return false;
    }
    state = state.copyWith(isLoading: true, clearError: true);
    final Dio dio = ref.read(dioProvider);
    try {
      final loginResp = await dio.post<Map<String, dynamic>>(
        '/auth/login',
        data: <String, dynamic>{'phone_number': normalized, 'password': password},
      );
      final tokens = loginResp.data ?? <String, dynamic>{};
      final accessToken = tokens['access_token'] as String?;
      final refreshToken = tokens['refresh_token'] as String?;
      if (accessToken == null) {
        throw Exception('Réponse de connexion invalide.');
      }

      final meResp = await dio.get<Map<String, dynamic>>(
        '/admin/me',
        options: Options(headers: <String, String>{'Authorization': 'Bearer $accessToken'}),
      );
      final me = meResp.data ?? <String, dynamic>{};
      final user = UserModel.fromJson(me);
      state = AuthState(user: user, accessToken: accessToken, refreshToken: refreshToken);
      await _storeRefreshToken(refreshToken);
      return true;
    } on DioException catch (e) {
      final Object? data = e.response?.data;
      final Object? rawDetail = data is Map ? data['detail'] : null;
      final String? detail = rawDetail is String ? rawDetail : null;
      final String fallback = e.response == null
          ? 'Serveur injoignable (${dio.options.baseUrl}). '
              "Vérifiez que l'API est démarrée."
          : 'Connexion impossible (erreur ${e.response?.statusCode} du serveur).';
      state = state.copyWith(isLoading: false, errorMessage: detail ?? fallback);
      return false;
    } catch (_) {
      state = state.copyWith(isLoading: false, errorMessage: 'Connexion impossible.');
      return false;
    }
  }

  /// Renouvelle le jeton d'accès expiré. Renvoie `false` si une reconnexion est
  /// nécessaire ou si le serveur est injoignable.
  Future<bool> refreshSession() async {
    final String? refreshToken = state.refreshToken;
    if (refreshToken == null) return false;
    try {
      final response = await ref.read(dioProvider).post<Map<String, dynamic>>(
        '/auth/refresh',
        data: <String, dynamic>{'refresh_token': refreshToken},
      );
      // L'utilisateur a pu se déconnecter pendant l'appel.
      if (state.refreshToken != refreshToken) return false;
      state = state.copyWith(
        accessToken: response.data!['access_token'] as String,
        refreshToken: response.data!['refresh_token'] as String,
      );
      await _storeRefreshToken(state.refreshToken);
      return true;
    } on DioException {
      return false;
    }
  }

  /// Rouvre la session serveur enregistrée sur l'appareil (rechargement de la
  /// page, redémarrage de l'application). Sans réseau, l'utilisateur se reconnecte.
  Future<bool> restoreSession() async {
    String? stored;
    try {
      stored = (await SharedPreferences.getInstance()).getString(_refreshTokenKey);
    } on Exception {
      return false;
    }
    if (stored == null || state.isAuthenticated) return false;
    try {
      final Dio dio = ref.read(dioProvider);
      final response = await dio.post<Map<String, dynamic>>(
        '/auth/refresh',
        data: <String, dynamic>{'refresh_token': stored},
      );
      final String accessToken = response.data!['access_token'] as String;
      final String refreshToken = response.data!['refresh_token'] as String;
      final meResp = await dio.get<Map<String, dynamic>>(
        '/admin/me',
        options: Options(headers: <String, String>{'Authorization': 'Bearer $accessToken'}),
      );
      // Une connexion manuelle a pu aboutir pendant la restauration.
      if (state.isAuthenticated) return false;
      state = AuthState(
        user: UserModel.fromJson(meResp.data ?? <String, dynamic>{}),
        accessToken: accessToken,
        refreshToken: refreshToken,
      );
      await _storeRefreshToken(refreshToken);
      return true;
    } on DioException catch (e) {
      // Jeton refusé (expiré, compte désactivé) : on l'oublie.
      if (e.response?.statusCode == 401) await _storeRefreshToken(null);
      return false;
    }
  }

  /// Connexion locale / hors ligne (fallback démo).
  bool loginOffline({
    required String phoneNumber,
    required String password,
    UserRole role = UserRole.secretary,
    String? memberId,
  }) {
    final normalized = phoneNumber.trim();
    if (!isValidPhone(normalized) || password.isEmpty) {
      return false;
    }
    state = AuthState(
      user: UserModel(
        id: 'local-${normalized.substring(4)}',
        phoneNumber: normalized,
        role: role,
        memberId: memberId,
        isActive: true,
        createdAt: DateTime.now(),
      ),
      accessToken: AuthState.offlineToken,
      refreshToken: null,
    );
    return true;
  }

  void logout() {
    state = const AuthState();
    _storeRefreshToken(null);
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(AuthNotifier.new);

/// Compatibilité: utilisateur courant (nullable).
final currentUserProvider = Provider<UserModel?>((ref) => ref.watch(authProvider).user);
