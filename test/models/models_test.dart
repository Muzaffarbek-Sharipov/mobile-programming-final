import 'package:flutter_test/flutter_test.dart';
import 'package:zakovat_club/models/models.dart';

void main() {
  group('AppUser', () {
    const user = AppUser(
      id: 'u1',
      name: 'Ali Valiyev',
      faculty: 'Computer Science',
      studentId: '240101',
      contact: '+998901234567',
      teamId: 't1',
    );

    test('new users are students', () {
      expect(user.role, Role.student);
      expect(user.isCoordinator, isFalse);
    });

    test('copyWith can clear the team', () {
      expect(user.copyWith(name: 'Ali').teamId, 't1');
      expect(user.copyWith(clearTeam: true).teamId, isNull);
    });

    test('toMap / fromMap round trip', () {
      final back = AppUser.fromMap('u1', user.toMap());
      expect(back.name, user.name);
      expect(back.studentId, '240101');
      expect(back.role, Role.student);
      expect(back.teamId, 't1');
    });

    test('reads coordinator role', () {
      final map = user.copyWith(role: Role.coordinator).toMap();
      expect(AppUser.fromMap('u1', map).isCoordinator, isTrue);
    });
  });

  group('Team', () {
    const team = Team(
      id: 't1',
      name: 'Bilimdonlar',
      captainId: 'u1',
      memberIds: ['u1', 'u2'],
      invitedIds: ['u3'],
    );

    test('helpers', () {
      expect(team.isCaptain('u1'), isTrue);
      expect(team.isCaptain('u2'), isFalse);
      expect(team.hasMember('u2'), isTrue);
      expect(team.isInvited('u3'), isTrue);
    });

    test('toMap / fromMap round trip', () {
      final back = Team.fromMap('t1', team.toMap());
      expect(back.name, 'Bilimdonlar');
      expect(back.memberIds, ['u1', 'u2']);
      expect(back.invitedIds, ['u3']);
    });

    test('fromMap with missing lists', () {
      final back = Team.fromMap('t2', {'name': 'New', 'captainId': 'u9'});
      expect(back.memberIds, isEmpty);
      expect(back.invitedIds, isEmpty);
    });
  });

  group('Question', () {
    test('toMap / fromMap round trip', () {
      const q = Question(
        id: 'q1',
        gameId: 'g1',
        round: 2,
        text: 'Capital of Uzbekistan?',
        answer: 'Tashkent',
      );
      final back = Question.fromMap('q1', q.toMap());
      expect(back.gameId, 'g1');
      expect(back.round, 2);
      expect(back.answer, 'Tashkent');
      expect(q.copyWith(round: 3).text, q.text);
    });
  });
}
