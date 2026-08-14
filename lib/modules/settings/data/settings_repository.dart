import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../models/app_settings.dart';

class SettingsRepository {
  SupabaseClient get _client => SupabaseConfig.client;

  Future<AppSettingsData> fetchSettings() async {
    final row = await _client
        .from('app_settings')
        .select('tax_rate, pwd_discount_rate, senior_discount_rate')
        .eq('id', 1)
        .single();
    return AppSettingsData.fromMap(row);
  }

  Future<void> updateTaxRate(double rate) async {
    await _client.from('app_settings').update({'tax_rate': rate}).eq('id', 1);
  }

  Future<void> updateDiscountRates({required double pwdRate, required double seniorRate}) async {
    await _client
        .from('app_settings')
        .update({'pwd_discount_rate': pwdRate, 'senior_discount_rate': seniorRate}).eq('id', 1);
  }
}
