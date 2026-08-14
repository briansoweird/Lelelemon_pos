import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../models/shift.dart';

class ShiftRepository {
  SupabaseClient get _client => SupabaseConfig.client;

  Future<Shift?> fetchOpenShift(String employeeId) async {
    final rows = await _client
        .from('shifts')
        .select('id, employee_id, clock_in, clock_out, employees(full_name)')
        .eq('employee_id', employeeId)
        .isFilter('clock_out', null)
        .order('clock_in', ascending: false)
        .limit(1);
    if (rows.isEmpty) return null;
    return Shift.fromMap(rows.first);
  }

  Future<Shift> clockIn(String employeeId) async {
    final row = await _client
        .from('shifts')
        .insert({'employee_id': employeeId})
        .select('id, employee_id, clock_in, clock_out, employees(full_name)')
        .single();
    return Shift.fromMap(row);
  }

  Future<void> clockOut(String shiftId) async {
    await _client.from('shifts').update({'clock_out': DateTime.now().toUtc().toIso8601String()}).eq('id', shiftId);
  }

  /// All shifts (any employee) whose clock-in falls within [from, to], for
  /// the admin attendance view.
  Future<List<Shift>> fetchShiftsForRange({required DateTime from, required DateTime to}) async {
    final rows = await _client
        .from('shifts')
        .select('id, employee_id, clock_in, clock_out, employees(full_name)')
        .gte('clock_in', from.toUtc().toIso8601String())
        .lte('clock_in', to.toUtc().toIso8601String())
        .order('clock_in', ascending: false);
    return rows.map(Shift.fromMap).toList();
  }
}
