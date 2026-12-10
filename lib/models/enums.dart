enum Role { student, coordinator }

enum GameStatus { upcoming, live, finished }

// Firestore keeps enums as plain strings. Unknown values fall back to the
// first option so one bad document can't crash the whole list.
T enumFromName<T extends Enum>(List<T> values, Object? name) {
  for (final v in values) {
    if (v.name == name) return v;
  }
  return values.first;
}
