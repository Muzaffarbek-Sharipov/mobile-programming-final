/// Thrown by repositories when something the user did can't go through
/// (wrong password, game is full, ...). [message] is safe to show in the UI.
class RepositoryException implements Exception {
  const RepositoryException(this.message);

  final String message;

  @override
  String toString() => message;
}
