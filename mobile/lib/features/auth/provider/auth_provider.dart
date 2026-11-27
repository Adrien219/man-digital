import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:man_digital/features/auth/models/user_model.dart';

final _phoneRegex = RegExp(r'^\+243[0-9]{9}$');

class AuthNotifier extends Notifier<UserModel?> {
  @override
  UserModel? build() => null;

  bool isValidPhone(String phone) => _phoneRegex.hasMatch(phone.trim());

  /// Connexion locale / hors ligne (sera reliée à /api/v1/auth/login en T1.2).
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
    state = UserModel(
      id: 'local-${normalized.substring(4)}',
      phoneNumber: normalized,
      role: role,
      memberId: memberId,
      isActive: true,
      createdAt: DateTime.now(),
    );
    return true;
  }

  void logout() {
    state = null;
  }
}

final authProvider = NotifierProvider<AuthNotifier, UserModel?>(
  AuthNotifier.new,
);