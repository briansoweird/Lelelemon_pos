import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/config/supabase_config.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../reports/providers/reports_provider.dart';
import '../models/employee.dart';
import '../providers/employee_provider.dart';
import '../providers/shift_provider.dart';
import '../widgets/employee_form_dialog.dart';

class EmployeesScreen extends StatefulWidget {
  const EmployeesScreen({super.key});

  @override
  State<EmployeesScreen> createState() => _EmployeesScreenState();
}

class _EmployeesScreenState extends State<EmployeesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<EmployeeProvider>().load();
      context.read<ShiftProvider>().loadTodayAttendance();
      context.read<ReportsProvider>().setRange(ReportsRange.today);
    });
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: const TabBar(tabs: [Tab(text: 'Staff'), Tab(text: 'Attendance')]),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => showEmployeeFormDialog(context),
          icon: const Icon(Icons.person_add_alt),
          label: const Text('Add Employee'),
        ),
        body: const TabBarView(
          children: [_StaffTab(), _AttendanceTab()],
        ),
      ),
    );
  }
}

class _StaffTab extends StatelessWidget {
  const _StaffTab();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<EmployeeProvider>();

    if (provider.isLoading) return const LoadingIndicator();
    if (provider.error != null) return ErrorRetry(message: provider.error!, onRetry: provider.load);

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      itemCount: provider.employees.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final employee = provider.employees[index];
        final isSelf = employee.id == SupabaseConfig.client.auth.currentUser?.id;
        return Card(
          child: ListTile(
            title: Text(employee.fullName),
            subtitle: Text(employee.email),
            leading: CircleAvatar(child: Text(employee.fullName.substring(0, 1).toUpperCase())),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButton<EmployeeRole>(
                  value: employee.role,
                  underline: const SizedBox.shrink(),
                  items: [
                    for (final role in EmployeeRole.values)
                      DropdownMenuItem(value: role, child: Text(role.label)),
                  ],
                  onChanged: (role) {
                    if (role != null) context.read<EmployeeProvider>().updateRole(employee.id, role);
                  },
                ),
                Switch(
                  value: employee.isActive,
                  onChanged: (v) => context.read<EmployeeProvider>().setActive(employee.id, v),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline),
                  tooltip: isSelf ? "You can't delete your own account" : 'Remove employee',
                  onPressed: isSelf ? null : () => _confirmDelete(context, employee),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _confirmDelete(BuildContext context, Employee employee) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove employee?'),
        content: Text(
          'This permanently deletes ${employee.fullName} (${employee.email}) and revokes their access. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton.tonal(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.errorContainer,
              foregroundColor: Theme.of(dialogContext).colorScheme.onErrorContainer,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    final error = await context.read<EmployeeProvider>().deleteEmployee(employee.id);
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(error ?? '${employee.fullName} was removed.'),
      ),
    );
  }
}

class _AttendanceTab extends StatelessWidget {
  const _AttendanceTab();

  @override
  Widget build(BuildContext context) {
    final shifts = context.watch<ShiftProvider>();
    final reports = context.watch<ReportsProvider>();

    if (shifts.isLoading) return const LoadingIndicator();
    if (shifts.error != null) {
      return ErrorRetry(message: shifts.error!, onRetry: shifts.loadTodayAttendance);
    }

    return RefreshIndicator(
      onRefresh: shifts.loadTodayAttendance,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: [
          Row(
            children: [
              Expanded(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Today's Sales", style: Theme.of(context).textTheme.bodySmall),
                        const SizedBox(height: 6),
                        Text(Formatters.currency(reports.summary.totalSales), style: Theme.of(context).textTheme.titleLarge),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Orders Today', style: Theme.of(context).textTheme.bodySmall),
                        const SizedBox(height: 6),
                        Text('${reports.summary.orderCount}', style: Theme.of(context).textTheme.titleLarge),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text('Time In / Time Out', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          if (shifts.todayAttendance.isEmpty)
            const Text('No one has clocked in today yet.')
          else
            Card(
              child: Column(
                children: [
                  for (final shift in shifts.todayAttendance)
                    ListTile(
                      title: Text(shift.employeeName),
                      subtitle: Text(
                        shift.isOpen
                            ? 'In: ${Formatters.dateTime(shift.clockIn)} · still clocked in'
                            : 'In: ${Formatters.dateTime(shift.clockIn)}  •  Out: ${Formatters.dateTime(shift.clockOut!)}',
                      ),
                      trailing: Text(_formatDuration(shift.duration)),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  String _formatDuration(Duration d) {
    final hours = d.inHours;
    final minutes = d.inMinutes.remainder(60);
    return '${hours}h ${minutes}m';
  }
}