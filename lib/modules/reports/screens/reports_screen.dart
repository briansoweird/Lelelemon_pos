import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../models/sales_summary.dart';
import '../providers/reports_provider.dart';
import '../utils/csv_export.dart';
import '../widgets/day_history_dialog.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<ReportsProvider>().load());
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ReportsProvider>();
    final summary = provider.summary;

    return RefreshIndicator(
      onRefresh: provider.load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: SegmentedButton<ReportsRange>(
                  segments: const [
                    ButtonSegment(value: ReportsRange.today, label: Text('Today')),
                    ButtonSegment(value: ReportsRange.last7Days, label: Text('7 Days')),
                    ButtonSegment(value: ReportsRange.last30Days, label: Text('30 Days')),
                  ],
                  selected: {provider.range},
                  onSelectionChanged: (selection) => provider.setRange(selection.first),
                ),
              ),
              const SizedBox(width: 12),
              IconButton(
                tooltip: 'Export top products (CSV)',
                icon: const Icon(Icons.download),
                onPressed: summary.topProducts.isEmpty ? null : () => CsvExport.downloadTopProducts(summary),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (provider.isLoading)
            const Padding(padding: EdgeInsets.only(top: 40), child: LoadingIndicator())
          else if (provider.error != null)
            ErrorRetry(message: provider.error!, onRetry: provider.load)
          else ...[
            Row(
              children: [
                Expanded(child: _StatCard(label: 'Total Sales', value: Formatters.currency(summary.totalSales))),
                const SizedBox(width: 12),
                Expanded(child: _StatCard(label: 'Orders', value: '${summary.orderCount}')),
                const SizedBox(width: 12),
                Expanded(child: _StatCard(label: 'Avg. Order', value: Formatters.currency(summary.averageOrder))),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatCard(label: 'This Month', value: Formatters.currency(provider.monthToDateTotal)),
                ),
              ],
            ),
            const SizedBox(height: 24),
            if (summary.dailyTotals.isNotEmpty) ...[
              Text('Sales Trend', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              SizedBox(height: 220, child: _SalesChart(summary: summary)),
              const SizedBox(height: 16),
              Text('Tap a date to see that day\'s sales.', style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 8),
              Card(
                child: Column(
                  children: [
                    for (final day in summary.dailyTotals.reversed)
                      ListTile(
                        title: Text(Formatters.day(day.day)),
                        trailing: Text(Formatters.currency(day.total)),
                        onTap: () => showDayHistoryDialog(context, day: day.day, orders: provider.historyForDay(day.day)),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],
            Text('Top Products', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            if (summary.topProducts.isEmpty)
              const Text('No sales in this period yet.')
            else
              Card(
                child: Column(
                  children: [
                    for (final product in summary.topProducts)
                      ListTile(
                        title: Text(product.productName),
                        subtitle: Text('${product.quantitySold} sold'),
                        trailing: Text(Formatters.currency(product.revenue)),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 24),
            Text('Sale History', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            if (provider.history.isEmpty)
              const Text('No sales in this period yet.')
            else
              Card(
                child: Column(
                  children: [
                    for (final order in provider.history)
                      ListTile(
                        title: Text(order.orderNumber),
                        subtitle: Text(
                          '${Formatters.dateTime(order.createdAt)} · ${order.employeeName} · ${order.paymentMethod}',
                        ),
                        trailing: Text(Formatters.currency(order.total)),
                      ),
                  ],
                ),
              ),
          ],
        ],
      ),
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

class _SalesChart extends StatelessWidget {
  const _SalesChart({required this.summary});

  final SalesSummary summary;

  @override
  Widget build(BuildContext context) {
    final totals = summary.dailyTotals;
    return BarChart(
      BarChartData(
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index < 0 || index >= totals.length) return const SizedBox.shrink();
                final day = totals[index].day;
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text('${day.month}/${day.day}', style: const TextStyle(fontSize: 11)),
                );
              },
            ),
          ),
        ),
        barGroups: [
          for (var i = 0; i < totals.length; i++)
            BarChartGroupData(
              x: i,
              barRods: [BarChartRodData(toY: totals[i].total, color: AppColors.primary, width: 18)],
            ),
        ],
      ),
    );
  }
}
