import 'package:crewpoint_app/app/features/dashboard/domain/models/member.dart';
import 'package:flutter_test/flutter_test.dart';

/// Whether a member's registration gave them their place (Spec #233 Req 60):
/// the server's `registrationGrant.groupIds`.
void main() {
  test('reads the registered groups from registrationGrant', () {
    final m = MemberModel.fromFirestore('u', {
      'roleIds': ['participant'],
      'groupIds': ['g1', 'g2'],
      'registrationGrant': {
        'roleId': 'participant',
        'groupIds': ['g1'],
      },
    });
    expect(m.registeredGroupIds, ['g1']);
    expect(m.registered, isTrue);
  });

  test('a member with no grant, or a null role in it, reads correctly', () {
    expect(
      MemberModel.fromFirestore('u', {
        'groupIds': ['g1'],
      }).registered,
      isFalse,
    );
    // They held the role before registering: roleId is null, still registered.
    expect(
      MemberModel.fromFirestore('u', {
        'registrationGrant': {
          'roleId': null,
          'groupIds': ['g1'],
        },
      }).registered,
      isTrue,
    );
  });
}
