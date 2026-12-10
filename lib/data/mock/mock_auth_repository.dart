import 'dart:async';

import '../../models/models.dart';
import '../auth_repository.dart';
import '../repository_exception.dart';
import 'mock_store.dart';

class MockAuthRepository implements AuthRepository {
  MockAuthRepository(this._store);

  final MockStore _store;
  String? _currentId;

  @override
  AppUser? get currentUser =>
      _currentId == null ? null : _store.users[_currentId];

  @override
  Stream<AppUser?> authStateChanges() => _store.watch(() => currentUser);

  @override
  Future<AppUser> signIn(String studentId, String password) async {
    await _store.delay();
    final id = studentId.trim();
    final user = _byStudentId(id);
    if (user == null || _store.passwords[id] != password) {
      throw const RepositoryException('Wrong student ID or password');
    }
    _currentId = user.id;
    _store.notify();
    return user;
  }

  @override
  Future<AppUser> signUp({
    required String name,
    required String faculty,
    required String studentId,
    required String contact,
    required String password,
  }) async {
    await _store.delay();
    final id = studentId.trim();
    if (_byStudentId(id) != null) {
      throw const RepositoryException(
        'An account with this student ID already exists',
      );
    }
    final user = AppUser(
      id: _store.newId('u'),
      name: name.trim(),
      faculty: faculty.trim(),
      studentId: id,
      contact: contact.trim(),
    );
    _store.users[user.id] = user;
    _store.passwords[id] = password;
    _currentId = user.id;
    _store.notify();
    return user;
  }

  @override
  Future<void> signOut() async {
    await _store.delay();
    _currentId = null;
    _store.notify();
  }

  @override
  Future<void> updateUser(AppUser user) async {
    await _store.delay();
    if (!_store.users.containsKey(user.id)) {
      throw const RepositoryException('User not found');
    }
    _store.users[user.id] = user;
    _store.notify();
  }

  @override
  Future<AppUser?> getUser(String id) async {
    await _store.delay();
    return _store.users[id];
  }

  @override
  Future<AppUser?> findByStudentId(String studentId) async {
    await _store.delay();
    return _byStudentId(studentId.trim());
  }

  @override
  Future<List<AppUser>> getUsers(List<String> ids) async {
    await _store.delay();
    return [for (final id in ids) ?_store.users[id]];
  }

  AppUser? _byStudentId(String studentId) {
    for (final user in _store.users.values) {
      if (user.studentId == studentId) return user;
    }
    return null;
  }
}
