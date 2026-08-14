enum EmployeeRole {
  admin,
  cashier;

  static EmployeeRole fromString(String value) {
    return EmployeeRole.values.firstWhere(
      (role) => role.name == value,
      orElse: () => EmployeeRole.cashier,
    );
  }

  String get label {
    switch (this) {
      case EmployeeRole.admin:
        return 'Admin';
      case EmployeeRole.cashier:
        return 'Cashier';
    }
  }
}

class Employee {
  const Employee({
    required this.id,
    required this.fullName,
    required this.email,
    required this.role,
    this.phone,
    this.isActive = true,
    required this.createdAt,
  });

  final String id;
  final String fullName;
  final String email;
  final EmployeeRole role;
  final String? phone;
  final bool isActive;
  final DateTime createdAt;

  bool get isAdmin => role == EmployeeRole.admin;

  factory Employee.fromMap(Map<String, dynamic> map) {
    return Employee(
      id: map['id'] as String,
      fullName: map['full_name'] as String,
      email: map['email'] as String,
      role: EmployeeRole.fromString(map['role'] as String),
      phone: map['phone'] as String?,
      isActive: map['is_active'] as bool? ?? true,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }
}
