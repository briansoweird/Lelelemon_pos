import 'package:flutter/foundation.dart';

import '../../../core/constants/app_constants.dart';
import '../data/settings_repository.dart';

class SettingsProvider extends ChangeNotifier {
  SettingsProvider({SettingsRepository? repository}) : _repository = repository ?? SettingsRepository() {
    load();
  }

  final SettingsRepository _repository;

  double taxRate = AppConstants.taxRate;
  double pwdDiscountRate = 0.20;
  double seniorDiscountRate = 0.20;
  bool isLoading = false;
  String? error;

  Future<void> load() async {
    isLoading = true;
    notifyListeners();
    try {
      final settings = await _repository.fetchSettings();
      taxRate = settings.taxRate;
      pwdDiscountRate = settings.pwdDiscountRate;
      seniorDiscountRate = settings.seniorDiscountRate;
      error = null;
    } catch (e) {
      error = 'Failed to load settings';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> updateTaxRate(double rate) async {
    try {
      await _repository.updateTaxRate(rate);
      taxRate = rate;
      notifyListeners();
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> updateDiscountRates({required double pwdRate, required double seniorRate}) async {
    try {
      await _repository.updateDiscountRates(pwdRate: pwdRate, seniorRate: seniorRate);
      pwdDiscountRate = pwdRate;
      seniorDiscountRate = seniorRate;
      notifyListeners();
      return true;
    } catch (e) {
      return false;
    }
  }
}
