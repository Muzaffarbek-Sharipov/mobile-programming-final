import '../models/models.dart';

/// Sign in / sign up and the `users` collection.
///
/// Users only type their student ID. The Firebase version turns it into
/// `<studentId>@zakovat.nuu` for Firebase Auth.
abstract class AuthRepository {
  /// Emits the signed-in user right away, then again on every change
  /// (sign in, sign out, profile update). null means signed out.
  Stream<AppUser?> authStateChanges();

  AppUser? get currentUser;

  /// Throws [RepositoryException] on a wrong student ID or password.
  Future<AppUser> signIn(String studentId, String password);

  /// Creates a student account and signs it in. Coordinators are never
  /// created here. Throws if the student ID is already taken.
  Future<AppUser> signUp({
    required String name,
    required String faculty,
    required String studentId,
    required String contact,
    required String password,
  });

  Future<void> signOut();

  /// Saves any user's profile, e.g. setting `teamId` when they join a team.
  Future<void> updateUser(AppUser user);

  Future<AppUser?> getUser(String id);

  /// Used for team invites, where people type a student ID.
  Future<AppUser?> findByStudentId(String studentId);

  /// Members of a team, in the same order as [ids]. Unknown ids are skipped.
  Future<List<AppUser>> getUsers(List<String> ids);
}
