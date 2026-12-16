/// Appartenance d'un membre à un département.
class MembershipModel {
  const MembershipModel({
    required this.id,
    required this.departmentId,
    required this.memberId,
  });

  final String id;
  final String departmentId;
  final String memberId;
}
