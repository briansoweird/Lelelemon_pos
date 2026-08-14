import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../employees/models/employee.dart';
import '../data/auth_repository.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

/// Tracks the signed-in Supabase user and their matching [Employee] profile.
/// Extends [ChangeNotifier] so it can also serve as a go_router
/// `refreshListenable`, re-evaluating redirects whenever auth state changes.
class AuthProvider extends ChangeNotifier {
  AuthProvider({AuthRepository? repository}) : _repository = repository ?? AuthRepository() {
    _sub = _repository.authStateChanges.listen((_) => _loadEmployee());
    _loadEmployee();
  }

  final AuthRepository _repository;
  late final StreamSubscription _sub;

  AuthStatus status = AuthStatus.unknown;
  Employee? employee;
  bool isLoading = false;
  String? error;

  bool get isSignedIn => status == AuthStatus.authenticated;

  Future<void> _loadEmployee() async {
    final user = _repository.currentUser;
    if (user == null) {
      employee = null;
      status = AuthStatus.unauthenticated;
      notifyListeners();
      return;
    }
    try {
      employee = await _repository.fetchEmployeeProfile(user.id);
      status = employee != null ? AuthStatus.authenticated : AuthStatus.unauthenticated;
    } catch (_) {
      status = AuthStatus.unauthenticated;
    }
    notifyListeners();
  }

  Future<bool> signIn({required String email, required String password}) async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      await _repository.signIn(email: email, password: password);
      await _loadEmployee();
      return status == AuthStatus.authenticated;
    } catch (e) {
      error = 'Invalid email or password';
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    await _repository.signOut();
  }

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}
