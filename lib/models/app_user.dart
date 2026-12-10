import 'enums.dart';

class AppUser {
  final String id;
  final String name;
  final String faculty;
  final String studentId;
  final String contact;
  final Role role;
  final String? teamId;

  const AppUser({
    required this.id,
    required this.name,
    required this.faculty,
    required this.studentId,
    required this.contact,
    this.role = Role.student,
    this.teamId,
  });

  bool get isCoordinator => role == Role.coordinator;
  bool get hasTeam => teamId != null;

  // teamId is nullable, so passing null can't mean "remove it".
  // Use clearTeam: true when the user leaves their team.
  AppUser copyWith({
    String? name,
    String? faculty,
    String? studentId,
    String? contact,
    Role? role,
    String? teamId,
    bool clearTeam = false,
  }) {
    return AppUser(
      id: id,
      name: name ?? this.name,
      faculty: faculty ?? this.faculty,
      studentId: studentId ?? this.studentId,
      contact: contact ?? this.contact,
      role: role ?? this.role,
      teamId: clearTeam ? null : (teamId ?? this.teamId),
    );
  }

  Map<String, dynamic> toMap() => {
    'name': name,
    'faculty': faculty,
    'studentId': studentId,
    'contact': contact,
    'role': role.name,
    'teamId': teamId,
  };

  factory AppUser.fromMap(String id, Map<String, dynamic> map) {
    return AppUser(
      id: id,
      name: map['name'] as String? ?? '',
      faculty: map['faculty'] as String? ?? '',
      studentId: map['studentId'] as String? ?? '',
      contact: map['contact'] as String? ?? '',
      role: enumFromName(Role.values, map['role']),
      teamId: map['teamId'] as String?,
    );
  }

  @override
  String toString() => 'AppUser($id, $name, ${role.name})';
}
