import 'package:flutter/foundation.dart';

import '../data/reports_repository.dart';
import '../models/sales_summary.dart';

enum ReportsRange { today, last7Days, last30Days }

class ReportsProvider extends ChangeNotifier {
  ReportsProvider({ReportsRepository? repository}) : _repository = repository ?? ReportsRepository();

  final ReportsRepository _repository;

  ReportsRange range = ReportsRange.last7Days;
  SalesSummary summary = SalesSummary.empty;
  List<OrderHistoryEntry> history = [];
  double monthToDateTotal = 0;
  bool isLoading = false;
  String? error;

  List<OrderHistoryEntry> historyForDay(DateTime day) {
    return history
        .where((o) => o.createdAt.year == day.year && o.createdAt.month == day.month && o.createdAt.day == day.day)
        .toList();
  }

  Future<void> load() async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      final now = DateTime.now();
      final to = DateTime(now.year, now.month, now.day, 23, 59, 59);
      final from = switch (range) {
        ReportsRange.today => DateTime(now.year, now.month, now.day),
        ReportsRange.last7Days => to.subtract(const Duration(days: 6)),
        ReportsRange.last30Days => to.subtract(const Duration(days: 29)),
      };
      final rangeStart = DateTime(from.year, from.month, from.day);
      final monthStart = DateTime(now.year, now.month, 1);
      final results = await Future.wait([
        _repository.getSummary(from: rangeStart, to: to),
        _repository.fetchOrderHistory(from: rangeStart, to: to),
        _repository.getSummary(from: monthStart, to: to),
      ]);
      summary = results[0] as SalesSummary;
      history = results[1] as List<OrderHistoryEntry>;
      monthToDateTotal = (results[2] as SalesSummary).totalSales;
    } catch (e) {
      error = 'Failed to load reports';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> setRange(ReportsRange value) async {
    range = value;
    await load();
  }
}
