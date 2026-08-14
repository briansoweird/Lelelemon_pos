import 'package:flutter/foundation.dart';

import '../data/employee_repository.dart';
import '../models/employee.dart';

class EmployeeProvider extends ChangeNotifier {
  EmployeeProvider({EmployeeRepository? repository}) : _repository = repository ?? EmployeeRepository();

  final EmployeeRepository _repository;

  List<Employee> employees = [];
  bool isLoading = false;
  String? error;

  Future<void> load() async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      employees = await _repository.fetchEmployees();
    } catch (e) {
      error = 'Failed to load employees';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<String?> createEmployee({
    required String fullName,
    required String email,
    required String password,
    required EmployeeRole role,
    String? phone,
  }) async {
    try {
      await _repository.createEmployee(
        fullName: fullName,
        email: email,
        password: password,
        role: role,
        phone: phone,
      );
      await load();
      return null;
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    }
  }

  Future<void> updateRole(String id, EmployeeRole role) async {
    await _repository.updateRole(id, role);
    await load();
  }

  Future<void> setActive(String id, bool isActive) async {
    await _repository.setActive(id, isActive);
    await load();
  }

  Future<String?> deleteEmployee(String id) async {
    try {
      await _repository.deleteEmployee(id);
      await load();
      return null;
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    }
  }
}