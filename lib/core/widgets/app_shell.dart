import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../modules/auth/providers/auth_provider.dart';
import '../../modules/settings/widgets/tax_settings_dialog.dart';
import 'responsive_scaffold.dart';

class _ShellDestination {
  const _ShellDestination({
    required this.path,
    required this.label,
    required this.icon,
    required this.selectedIcon,
    this.adminOnly = false,
  });

  final String path;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final bool adminOnly;
}

const _destinations = [
  _ShellDestination(
    path: '/dashboard',
    label: 'Dashboard',
    icon: Icons.dashboard_outlined,
    selectedIcon: Icons.dashboard,
  ),
  _ShellDestination(
    path: '/pos',
    label: 'Sell',
    icon: Icons.point_of_sale_outlined,
    selectedIcon: Icons.point_of_sale,
  ),
  _ShellDestination(
    path: '/products',
    label: 'Products',
    icon: Icons.inventory_2_outlined,
    selectedIcon: Icons.inventory_2,
  ),
  _ShellDestination(
    path: '/inventory',
    label: 'Inventory',
    icon: Icons.warehouse_outlined,
    selectedIcon: Icons.warehouse,
    adminOnly: true,
  ),
  _ShellDestination(
    path: '/employees',
    label: 'Employees',
    icon: Icons.badge_outlined,
    selectedIcon: Icons.badge,
    adminOnly: true,
  ),
  _ShellDestination(
    path: '/reports',
    label: 'Reports',
    icon: Icons.bar_chart_outlined,
    selectedIcon: Icons.bar_chart,
    adminOnly: true,
  ),
];

/// The authenticated app shell: persistent nav + sign-out action, wrapping
/// whichever module route go_router has matched into [child].
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final isAdmin = auth.employee?.isAdmin ?? false;

    final visible = _destinations.where((d) => !d.adminOnly || isAdmin).toList();

    final location = GoRouterState.of(context).matchedLocation;
    var selectedIndex = visible.indexWhere((d) => location.startsWith(d.path));
    if (selectedIndex < 0) selectedIndex = 0;

    return ResponsiveScaffold(
      title: visible[selectedIndex].label,
      selectedIndex: selectedIndex,
      onDestinationSelected: (index) => context.go(visible[index].path),
      destinations: visible
          .map((d) => NavDestinationItem(label: d.label, icon: d.icon, selectedIcon: d.selectedIcon))
          .toList(),
      actions: [
        if (isAdmin)
          IconButton(
            tooltip: 'Store settings',
            icon: const Icon(Icons.percent),
            onPressed: () => showTaxSettingsDialog(context),
          ),
        IconButton(
          tooltip: 'Sign out',
          icon: const Icon(Icons.logout),
          onPressed: () => context.read<AuthProvider>().signOut(),
        ),
      ],
      body: child,
    );
  }
}
