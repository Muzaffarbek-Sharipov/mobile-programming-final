import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/data.dart';
import '../models/models.dart';
import 'repository_providers.dart';

/// The signed-in user, or null when signed out.
///
/// ```dart
/// final user = ref.watch(authProvider);           // AsyncValue<AppUser?>
/// await ref.read(authProvider.notifier).signIn(id, password);
/// ```
final authProvider = StreamNotifierProvider<AuthNotifier, AppUser?>(
  AuthNotifier.new,
);

class AuthNotifier extends StreamNotifier<AppUser?> {
  AuthRepository get _repo => ref.read(authRepositoryProvider);

  @override
  Stream<AppUser?> build() =>
      ref.watch(authRepositoryProvider).authStateChanges();

  /// Logs in with a student ID and password.
  /// Throws [RepositoryException] if they don't match.
  Future<AppUser> signIn(String studentId, String password) =>
      _repo.signIn(studentId, password);

  /// Creates a student account and logs it in.
  /// Throws [RepositoryException] if the student ID is taken.
  Future<AppUser> signUp({
    required String name,
    required String faculty,
    required String studentId,
    required String contact,
    required String password,
  }) {
    return _repo.signUp(
      name: name,
      faculty: faculty,
      studentId: studentId,
      contact: contact,
      password: password,
    );
  }

  /// Logs out. [authProvider] becomes null, send the user to `/auth`.
  Future<void> signOut() => _repo.signOut();

  /// Changes the phone / Telegram contact of the current user.
  Future<void> updateContact(String contact) async {
    final user = currentUserOrThrow(ref);
    await _repo.updateUser(user.copyWith(contact: contact.trim()));
  }
}

/// The signed-in user for notifier methods. Throws a readable error if
/// nobody is signed in, which should only happen if a screen forgot a check.
AppUser currentUserOrThrow(Ref ref) {
  final user = ref.read(authRepositoryProvider).currentUser;
  if (user == null) throw const RepositoryException('Please log in first');
  return user;
}
