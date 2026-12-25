import 'package:flutter_test/flutter_test.dart';
import 'package:man_digital/features/auth/models/user_model.dart';

void main() {
  test(
    'un compte se présente par le nom de sa fiche membre, sinon par son numéro',
    () {
      final UserModel named = UserModel.fromJson(<String, dynamic>{
        'id': 'u1',
        'phone_number': '+243900000001',
        'role': 'treasurer',
        'member_id': 'm1',
        'display_name': 'Exemple Fictif',
      });
      expect(named.label, 'Exemple Fictif');
      expect(UserModel.fromJson(named.toJson()).displayName, 'Exemple Fictif');

      final UserModel bare = UserModel.fromJson(<String, dynamic>{
        'id': 'u2',
        'phone_number': '+243900000002',
        'role': 'super_admin',
      });
      expect(bare.label, '+243900000002');
    },
  );
}
