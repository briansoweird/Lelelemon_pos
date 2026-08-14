import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../auth/providers/auth_provider.dart';
import '../../employees/providers/shift_provider.dart';
import '../../reports/providers/reports_provider.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ReportsProvider>().setRange(ReportsRange.today);
      final employeeId = context.read<AuthProvider>().employee?.id;
      if (employeeId != null) context.read<ShiftProvider>().loadMyShift(employeeId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final reports = context.watch<ReportsProvider>();
    final shift = context.watch<ShiftProvider>();
    final summary = reports.summary;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Welcome, ${auth.employee?.fullName ?? ''}',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 4),
        Text('Here\'s how today is going.', style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 16),
        _ClockCard(shift: shift, employeeId: auth.employee?.id),
        const SizedBox(height: 24),
        if (reports.isLoading)
          const LoadingIndicator()
        else
          Row(
            children: [
              Expanded(child: _StatCard(label: "Today's Sales", value: Formatters.currency(summary.totalSales))),
              const SizedBox(width: 12),
              Expanded(child: _StatCard(label: 'Orders', value: '${summary.orderCount}')),
            ],
          ),
        const SizedBox(height: 32),
        Text('Quick Actions', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _ActionCard(icon: Icons.point_of_sale, label: 'New Sale', onTap: () => context.go('/pos')),
            _ActionCard(icon: Icons.inventory_2, label: 'Products', onTap: () => context.go('/products')),
            if (auth.employee?.isAdmin ?? false) ...[
              _ActionCard(icon: Icons.warehouse, label: 'Inventory', onTap: () => context.go('/inventory')),
              _ActionCard(icon: Icons.badge, label: 'Employees', onTap: () => context.go('/employees')),
              _ActionCard(icon: Icons.bar_chart, label: 'Reports', onTap: () => context.go('/reports')),
            ],
          ],
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 6),
            Text(value, style: Theme.of(context).textTheme.titleLarge),
          ],
        ),
      ),
    );
  }
}

class _ClockCard extends StatelessWidget {
  const _ClockCard({required this.shift, required this.employeeId});

  final ShiftProvider shift;
  final String? employeeId;

  @override
  Widget build(BuildContext context) {
    final openShift = shift.myOpenShift;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(openShift != null ? Icons.timer_outlined : Icons.timer_off_outlined),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                openShift != null
                    ? 'Clocked in at ${Formatters.dateTime(openShift.clockIn)}'
                    : 'Not clocked in',
              ),
            ),
            AppButton(
              label: openShift != null ? 'Clock Out' : 'Clock In',
              outlined: openShift != null,
              loading: shift.isLoading,
              onPressed: employeeId == null
                  ? null
                  : () => openShift != null ? shift.clockOut() : shift.clockIn(employeeId!),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Icon(icon, size: 28),
              const SizedBox(height: 8),
              Text(label),
            ],
          ),
        ),
      ),
    );
  }
}
