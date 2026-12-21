import 'dart:convert';

import 'package:datarunmobile/core/user_session/user_session.dart';
import 'package:flutter_test/flutter_test.dart';

/// The session as the phone stores it: a session stored by 6.1.2 reads,
/// and what this version stores a rollback to 6.1.2 reads.
void main() {
  test('a session stored by 6.1.2, with every field it kept, reads', () {
    final stored = UserSession.fromJsonString(jsonEncode({
      'id': 'Usr0000001a',
      'username': 'field-user',
      'firstName': 'Field',
      'lastName': 'User',
      'mobile': '700000001',
      'email': null,
      'langKey': 'ar',
      'activated': true,
      'imageUrl': null,
      'authorities': ['ROLE_USER'],
      'submissionCount': null,
      'assignmentCount': null,
      'orgUnitCount': null,
      'activityUIDs': ['Act0000001a'],
      'userTeamsUIDs': ['Tm00000001a'],
      'managedTeamsUIDs': [],
      'userGroupsUIDs': [],
      'userFormsUIDs': ['Frm0000001a'],
      'practice': false,
      'practiceStartedAt': null,
    }));

    expect(stored.username, 'field-user');
    expect(stored.firstName, 'Field');
    expect(stored.mobile, '700000001');
    expect(stored.userTeamsUIDs, ['Tm00000001a']);
  });

  test(
      'what it stores keeps the keys 6.1.2 casts strictly: id, username '
      'and activated', () {
    const session = UserSession(
      id: 'Usr0000001a',
      username: 'field-user',
      userTeamsUIDs: ['Tm00000001a'],
    );

    final json = jsonDecode(session.toJsonString()) as Map<String, dynamic>;

    expect(json['id'], isA<String>());
    expect(json['username'], isA<String>());
    expect(json['activated'], isTrue);
    expect(UserSession.fromJson(json).userTeamsUIDs, ['Tm00000001a']);
  });
}
