import 'package:flutter/foundation.dart';

import '../data/shift_repository.dart';
import '../models/shift.dart';

class ShiftProvider extends ChangeNotifier {
  ShiftProvider({ShiftRepository? repository}) : _repository = repository ?? ShiftRepository();

  final ShiftRepository _repository;

  Shift? myOpenShift;
  List<Shift> todayAttendance = [];
  bool isLoading = false;
  String? error;

  Future<void> loadMyShift(String employeeId) async {
    try {
      myOpenShift = await _repository.fetchOpenShift(employeeId);
      notifyListeners();
    } catch (_) {
      // Non-fatal: the clock-in card just won't reflect an in-progress shift.
    }
  }

  Future<void> clockIn(String employeeId) async {
    isLoading = true;
    notifyListeners();
    try {
      myOpenShift = await _repository.clockIn(employeeId);
    } catch (e) {
      error = 'Failed to clock in';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> clockOut() async {
    final shift = myOpenShift;
    if (shift == null) return;
    isLoading = true;
    notifyListeners();
    try {
      await _repository.clockOut(shift.id);
      myOpenShift = null;
    } catch (e) {
      error = 'Failed to clock out';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadTodayAttendance() async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      final now = DateTime.now();
      final from = DateTime(now.year, now.month, now.day);
      final to = DateTime(now.year, now.month, now.day, 23, 59, 59);
      todayAttendance = await _repository.fetchShiftsForRange(from: from, to: to);
    } catch (e) {
      error = 'Failed to load attendance';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}
