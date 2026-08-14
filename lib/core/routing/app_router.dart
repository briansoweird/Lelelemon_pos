import 'package:go_router/go_router.dart';

import '../../modules/auth/providers/auth_provider.dart';
import '../../modules/auth/screens/login_screen.dart';
import '../../modules/dashboard/screens/dashboard_screen.dart';
import '../../modules/employees/screens/employees_screen.dart';
import '../../modules/products/screens/inventory_screen.dart';
import '../../modules/products/screens/products_screen.dart';
import '../../modules/pos/screens/pos_screen.dart';
import '../../modules/reports/screens/reports_screen.dart';
import '../widgets/app_shell.dart';

GoRouter buildRouter(AuthProvider authProvider) {
  return GoRouter(
    initialLocation: '/dashboard',
    refreshListenable: authProvider,
    redirect: (context, state) {
      final isLoggedIn = authProvider.isSignedIn;
      final isLoggingIn = state.matchedLocation == '/login';

      if (authProvider.status == AuthStatus.unknown) return null;
      if (!isLoggedIn && !isLoggingIn) return '/login';
      if (isLoggedIn && isLoggingIn) return '/dashboard';
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      ShellRoute(
        builder: (context, state, child) => AppShell(child: child),
        routes: [
          GoRoute(path: '/dashboard', builder: (context, state) => const DashboardScreen()),
          GoRoute(path: '/pos', builder: (context, state) => const PosScreen()),
          GoRoute(path: '/products', builder: (context, state) => const ProductsScreen()),
          GoRoute(path: '/inventory', builder: (context, state) => const InventoryScreen()),
          GoRoute(path: '/employees', builder: (context, state) => const EmployeesScreen()),
          GoRoute(path: '/reports', builder: (context, state) => const ReportsScreen()),
        ],
      ),
    ],
  );
}
