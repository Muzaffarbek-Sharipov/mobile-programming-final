class Team {
  final String id;
  final String name;
  final String captainId;
  final List<String> memberIds;
  final List<String> invitedIds;

  const Team({
    required this.id,
    required this.name,
    required this.captainId,
    this.memberIds = const [],
    this.invitedIds = const [],
  });

  bool isCaptain(String userId) => captainId == userId;
  bool hasMember(String userId) => memberIds.contains(userId);
  bool isInvited(String userId) => invitedIds.contains(userId);

  Team copyWith({
    String? name,
    String? captainId,
    List<String>? memberIds,
    List<String>? invitedIds,
  }) {
    return Team(
      id: id,
      name: name ?? this.name,
      captainId: captainId ?? this.captainId,
      memberIds: memberIds ?? this.memberIds,
      invitedIds: invitedIds ?? this.invitedIds,
    );
  }

  Map<String, dynamic> toMap() => {
    'name': name,
    'captainId': captainId,
    'memberIds': memberIds,
    'invitedIds': invitedIds,
  };

  factory Team.fromMap(String id, Map<String, dynamic> map) {
    return Team(
      id: id,
      name: map['name'] as String? ?? '',
      captainId: map['captainId'] as String? ?? '',
      memberIds: List<String>.from(map['memberIds'] as List? ?? const []),
      invitedIds: List<String>.from(map['invitedIds'] as List? ?? const []),
    );
  }

  @override
  String toString() => 'Team($id, $name, ${memberIds.length} members)';
}
