import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'core/config/supabase_config.dart';
import 'core/constants/app_constants.dart';
import 'core/constants/app_theme.dart';
import 'core/routing/app_router.dart';
import 'modules/auth/providers/auth_provider.dart';
import 'modules/employees/providers/employee_provider.dart';
import 'modules/employees/providers/shift_provider.dart';
import 'modules/pos/providers/cart_provider.dart';
import 'modules/products/providers/inventory_provider.dart';
import 'modules/products/providers/product_provider.dart';
import 'modules/reports/providers/reports_provider.dart';
import 'modules/settings/providers/settings_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseConfig.init();

  final authProvider = AuthProvider();
  final router = buildRouter(authProvider);

  runApp(LelelemonApp(authProvider: authProvider, router: router));
}

class LelelemonApp extends StatelessWidget {
  const LelelemonApp({super.key, required this.authProvider, required this.router});

  final AuthProvider authProvider;
  final GoRouter router;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: authProvider),
        ChangeNotifierProvider(create: (_) => ProductProvider()),
        ChangeNotifierProvider(create: (_) => InventoryProvider()),
        ChangeNotifierProvider(create: (_) => EmployeeProvider()),
        ChangeNotifierProvider(create: (_) => ShiftProvider()),
        ChangeNotifierProvider(create: (_) => ReportsProvider()),
        ChangeNotifierProvider(create: (_) => SettingsProvider()),
        ChangeNotifierProxyProvider<SettingsProvider, CartProvider>(
          create: (_) => CartProvider(),
          update: (_, settings, cart) => cart!
            ..setTaxRate(settings.taxRate)
            ..setDiscountRates(pwdRate: settings.pwdDiscountRate, seniorRate: settings.seniorDiscountRate),
        ),
      ],
      child: MaterialApp.router(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        routerConfig: router,
      ),
    );
  }
}
