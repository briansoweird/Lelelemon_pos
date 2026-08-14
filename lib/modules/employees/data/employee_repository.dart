import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../models/employee.dart';

class EmployeeRepository {
  SupabaseClient get _client => SupabaseConfig.client;

  Future<List<Employee>> fetchEmployees() async {
    final rows = await _client.from('employees').select().order('full_name');
    return rows.map(Employee.fromMap).toList();
  }

  /// Creates a new auth user + employee profile via the `create-employee`
  /// edge function, since minting an auth user requires the service role key
  /// which the client can never hold.
  Future<void> createEmployee({
    required String fullName,
    required String email,
    required String password,
    required EmployeeRole role,
    String? phone,
  }) async {
    final response = await _client.functions.invoke(
      'create-employee',
      body: {
        'full_name': fullName,
        'email': email,
        'password': password,
        'role': role.name,
        if (phone != null && phone.isNotEmpty) 'phone': phone,
      },
    );
    if (response.status != 201) {
      final message = (response.data is Map) ? response.data['error'] : null;
      throw Exception(message ?? 'Failed to create employee');
    }
  }

  Future<void> updateRole(String id, EmployeeRole role) async {
    await _client.from('employees').update({'role': role.name}).eq('id', id);
  }

  Future<void> setActive(String id, bool isActive) async {
    await _client.from('employees').update({'is_active': isActive}).eq('id', id);
  }

  /// Deletes the employee profile + their auth user via the
  /// `delete-employee` edge function, since removing an auth user requires
  /// the service role key which the client can never hold.
  Future<void> deleteEmployee(String id) async {
    final response = await _client.functions.invoke(
      'delete-employee',
      body: {'employee_id': id},
    );
    if (response.status != 200) {
      final message = (response.data is Map) ? response.data['error'] : null;
      throw Exception(message ?? 'Failed to delete employee');
    }
  }
}