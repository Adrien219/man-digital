import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:man_digital/core/database/app_database.dart';
import 'package:man_digital/features/auth/models/user_model.dart';
import 'package:man_digital/features/auth/providers/auth_provider.dart';
import 'package:man_digital/features/members/models/member_model.dart';
import 'package:man_digital/features/members/providers/members_provider.dart';

void main() {
test('Sauvegarde hors ligne ajoute le membre en cache drift et dans la file sync', () async {
final db = AppDatabase(NativeDatabase.memory());
final container = ProviderContainer(
  overrides: [appDatabaseProvider.overrideWithValue(db)],
);
addTearDown(() async {
  container.dispose();
  await db.close();
});

final repo = container.read(memberRepositoryProvider);
await repo.saveMemberOffline(
  const MemberModel(
    id: 'm-1',
    firstName: 'Jean',
    lastName: 'Kabila',
    phoneNumber: '+243810000001',
    status: MemberStatus.membreBaptise,
  ),
  isNew: true,
);

final members = await container.read(membersListProvider.future);
final pendingCount = await container.read(pendingSyncCountProvider.future);

expect(members.length, 1);
expect(members.first.fullName, 'Jean Kabila');
expect(pendingCount, 1);
});

test('Validation numéro +243 et permissions annuaire par rôle', () {
final container = ProviderContainer();
addTearDown(container.dispose);

final auth = container.read(authProvider.notifier);
expect(auth.loginOffline(phoneNumber: '0810000001', password: 'secret'), isFalse);
expect(
  auth.loginOffline(
    phoneNumber: '+243810000001',
    password: 'secret',
    role: UserRole.member,
  ),
  isTrue,
);
expect(container.read(canCurrentUserViewDirectoryProvider), isFalse);
});
}
