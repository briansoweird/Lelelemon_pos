import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../../employees/models/employee.dart';

class AuthRepository {
  SupabaseClient get _client => SupabaseConfig.client;

  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  User? get currentUser => _client.auth.currentUser;

  Future<void> signIn({required String email, required String password}) async {
    await _client.auth.signInWithPassword(email: email, password: password);
  }

  Future<void> signOut() async {
    await _client.auth.signOut();
  }

  Future<Employee?> fetchEmployeeProfile(String userId) async {
    final row = await _client.from('employees').select().eq('id', userId).maybeSingle();
    if (row == null) return null;
    return Employee.fromMap(row);
  }
}
