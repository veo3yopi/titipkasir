import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/app_db.dart';
import '../../utils/currency.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key, this.drawer});

  final Widget? drawer;

  @override
  Widget build(BuildContext context) {
    final db = context.read<AppDb>();

    return Scaffold(
      drawer: drawer,
      appBar: AppBar(title: const Text('Dashboard')),
      body: FutureBuilder<Map<String, Object?>>(
        future: db.getDashboardStats(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final stats = snapshot.data ?? {};
          final barang = (stats['barang'] as int?) ?? 0;
          final kategori = (stats['kategori'] as int?) ?? 0;
          final supplier = (stats['supplier'] as int?) ?? 0;
          final batchOpen = (stats['batch_open'] as int?) ?? 0;
          final todayCount = (stats['today_count'] as int?) ?? 0;
          final todaySum = (stats['today_sum'] as int?) ?? 0;
          final start = (stats['today_start'] as int?) ?? 0;
          final end = (stats['today_end'] as int?) ?? 0;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _HeroSummary(
                dateText: _fmtDate(DateTime.now()),
                total: todaySum,
                count: todayCount,
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _StatCard(
                    label: 'Produk',
                    value: barang.toString(),
                    icon: Icons.inventory_2_outlined,
                  ),
                  _StatCard(
                    label: 'Kategori',
                    value: kategori.toString(),
                    icon: Icons.category_outlined,
                  ),
                  _StatCard(
                    label: 'Supplier',
                    value: supplier.toString(),
                    icon: Icons.people_outline,
                  ),
                  _StatCard(
                    label: 'Batch Open',
                    value: batchOpen.toString(),
                    icon: Icons.inventory,
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                'Transaksi Hari Ini',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              FutureBuilder<List<Map<String, Object?>>>(
                future: db.getPenjualanByRange(start, end),
                builder: (context, txSnapshot) {
                  if (txSnapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final rows = txSnapshot.data ?? [];
                  if (rows.isEmpty) {
                    return const _EmptyCard(
                      message: 'Belum ada transaksi hari ini.',
                    );
                  }
                  return Column(
                    children: rows
                        .take(5)
                        .map((row) => _TodayTxTile(row: row))
                        .toList(),
                  );
                },
              ),
              const SizedBox(height: 20),
              Text(
                'Perbandingan 7 Hari Terakhir',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              FutureBuilder<List<Map<String, Object?>>>(
                future: db.getDailySalesSummary(7),
                builder: (context, chartSnapshot) {
                  if (chartSnapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final data = chartSnapshot.data ?? [];
                  if (data.isEmpty) {
                    return const _EmptyCard(
                      message: 'Belum ada data penjualan.',
                    );
                  }
                  return _SalesChartCard(data: data);
                },
              ),
            ],
          );
        },
      ),
    );
  }
}

class _HeroSummary extends StatelessWidget {
  const _HeroSummary({
    required this.dateText,
    required this.total,
    required this.count,
  });

  final String dateText;
  final int total;
  final int count;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            colorScheme.primary.withValues(alpha: 0.90),
            colorScheme.primary.withValues(alpha: 0.70),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ringkasan Hari Ini',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colorScheme.onPrimary,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  dateText,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colorScheme.onPrimary.withValues(alpha: 0.85),
                      ),
                ),
                const SizedBox(height: 12),
                Text(
                  formatRupiah(total),
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: colorScheme.onPrimary,
                      ),
                ),
                const SizedBox(height: 6),
                Text(
                  '$count transaksi',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colorScheme.onPrimary.withValues(alpha: 0.85),
                      ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: colorScheme.onPrimary.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: colorScheme.onPrimary),
            ),
            child: Icon(
              Icons.point_of_sale,
              size: 26,
              color: colorScheme.primary,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return Container(
      width: (MediaQuery.of(context).size.width - 16 * 2 - 12) / 2,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Row(
        children: [
          Container(
            width: 6,
            height: 42,
            decoration: BoxDecoration(
              color: accent,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Icon(icon,
              size: 18, color: Theme.of(context).colorScheme.onSurfaceVariant),
        ],
      ),
    );
  }
}

class _TodayTxTile extends StatelessWidget {
  const _TodayTxTile({required this.row});

  final Map<String, Object?> row;

  @override
  Widget build(BuildContext context) {
    final id = row['id'] as int;
    final total = (row['total'] as int?) ?? 0;
    final tanggal =
        DateTime.fromMillisecondsSinceEpoch(row['tanggal'] as int);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(_fmtTime(tanggal)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Transaksi #$id',
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              formatRupiah(total),
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Text(message),
    );
  }
}

class _SalesChartCard extends StatelessWidget {
  const _SalesChartCard({required this.data});

  final List<Map<String, Object?>> data;

  @override
  Widget build(BuildContext context) {
    final totals = data
        .map((e) => (e['total'] as int?) ?? 0)
        .map((e) => e.toDouble())
        .toList();
    final maxY = totals.isEmpty
        ? 0.0
        : (totals.reduce((a, b) => a > b ? a : b) * 1.2)
            .clamp(1.0, 1e12)
            .toDouble();

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: SizedBox(
        height: 220,
        child: BarChart(
          BarChartData(
            gridData: FlGridData(
              show: true,
              drawVerticalLine: false,
              horizontalInterval: maxY / 3,
              getDrawingHorizontalLine: (value) => FlLine(
                color: Theme.of(context)
                    .colorScheme
                    .outlineVariant
                    .withValues(alpha: 0.4),
                strokeWidth: 1,
              ),
            ),
            borderData: FlBorderData(show: false),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              rightTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 36,
                  interval: maxY / 3,
                  getTitlesWidget: (value, meta) {
                    if (value == 0) return const SizedBox.shrink();
                    return Text(
                      _compact(value),
                      style: Theme.of(context).textTheme.labelSmall,
                    );
                  },
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 28,
                  getTitlesWidget: (value, meta) {
                    final index = value.toInt();
                    if (index < 0 || index >= data.length) {
                      return const SizedBox.shrink();
                    }
                    final date = DateTime.fromMillisecondsSinceEpoch(
                      data[index]['date'] as int,
                    );
                    final label =
                        '${date.day.toString().padLeft(2, '0')}/'
                        '${date.month.toString().padLeft(2, '0')}';
                    return Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        label,
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    );
                  },
                ),
              ),
            ),
            maxY: maxY,
            barTouchData: BarTouchData(
              enabled: true,
              touchTooltipData: BarTouchTooltipData(
                getTooltipItem: (group, groupIndex, rod, rodIndex) {
                  final date = DateTime.fromMillisecondsSinceEpoch(
                    data[group.x]['date'] as int,
                  );
                  return BarTooltipItem(
                    '${_fmtDate(date)}\n${formatRupiah(rod.toY)}',
                    Theme.of(context).textTheme.bodySmall!,
                  );
                },
              ),
            ),
            barGroups: List.generate(data.length, (index) {
              final total = totals[index];
              return BarChartGroupData(
                x: index,
                barRods: [
                  BarChartRodData(
                    toY: total,
                    width: 18,
                    borderRadius: BorderRadius.circular(6),
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ],
              );
            }),
          ),
        ),
      ),
    );
  }
}

String _fmtDate(DateTime date) {
  return '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/'
      '${date.year}';
}

String _fmtTime(DateTime date) {
  return '${date.hour.toString().padLeft(2, '0')}:'
      '${date.minute.toString().padLeft(2, '0')}';
}

String _compact(num value) {
  if (value >= 1000000000) {
    return '${(value / 1000000000).toStringAsFixed(1)}B';
  }
  if (value >= 1000000) {
    return '${(value / 1000000).toStringAsFixed(1)}M';
  }
  if (value >= 1000) {
    return '${(value / 1000).toStringAsFixed(1)}K';
  }
  return value.toStringAsFixed(0);
}
