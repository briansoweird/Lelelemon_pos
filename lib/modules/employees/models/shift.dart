class Shift {
  const Shift({
    required this.id,
    required this.employeeId,
    required this.employeeName,
    required this.clockIn,
    this.clockOut,
  });

  final String id;
  final String employeeId;
  final String employeeName;
  final DateTime clockIn;
  final DateTime? clockOut;

  bool get isOpen => clockOut == null;

  Duration get duration => (clockOut ?? DateTime.now()).difference(clockIn);

  factory Shift.fromMap(Map<String, dynamic> map) {
    final employee = map['employees'] as Map<String, dynamic>?;
    return Shift(
      id: map['id'] as String,
      employeeId: map['employee_id'] as String,
      employeeName: employee?['full_name'] as String? ?? 'Unknown',
      clockIn: DateTime.parse(map['clock_in'] as String).toLocal(),
      clockOut: map['clock_out'] == null ? null : DateTime.parse(map['clock_out'] as String).toLocal(),
    );
  }
}
