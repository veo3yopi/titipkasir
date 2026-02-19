import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/app_db.dart';

class StockSummaryPage extends StatefulWidget {
  const StockSummaryPage({super.key, this.drawer});

  final Widget? drawer;

  @override
  State<StockSummaryPage> createState() => _StockSummaryPageState();
}

class _StockSummaryPageState extends State<StockSummaryPage> {
  Future<List<Map<String, Object?>>>? _future;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future ??= context.read<AppDb>().getStockSummary();
  }

  Future<void> _refresh() async {
    setState(() {
      _future = context.read<AppDb>().getStockSummary();
    });
    await _future;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: widget.drawer,
      appBar: AppBar(title: const Text('Ringkasan Stok')),
      body: FutureBuilder<List<Map<String, Object?>>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final rows = snapshot.data ?? [];
          if (rows.isEmpty) {
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                children: const [
                  SizedBox(height: 120),
                  Center(child: Text('Belum ada data stok.')),
                ],
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: rows.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final row = rows[index];
                final nama = row['barang_nama'] as String? ?? '-';
                final satuan = row['satuan'] as String? ?? '';
                final masuk = (row['qty_masuk'] as int?) ?? 0;
                final terjual = (row['qty_terjual'] as int?) ?? 0;
                final retur = (row['qty_retur'] as int?) ?? 0;
                final sisaRaw = masuk - terjual - retur;
                final sisa = sisaRaw < 0 ? 0 : sisaRaw;
                final masukStyle = TextStyle(
                  color: Colors.blue.shade700,
                  fontWeight: FontWeight.w600,
                );
                final terjualStyle = TextStyle(
                  color: Colors.green.shade700,
                );
                final returStyle = TextStyle(
                  color: Colors.red.shade700,
                );
                final sisaStyle = TextStyle(
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.w700,
                );
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      radius: 16,
                      backgroundColor: Theme.of(context)
                          .colorScheme
                          .surfaceContainerHighest,
                      child: Text('${index + 1}'),
                    ),
                    title: Text(nama),
                    subtitle: Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Text('Masuk $masuk', style: masukStyle),
                        Text('Terjual $terjual', style: terjualStyle),
                        Text('Retur $retur', style: returStyle),
                        Text('Sisa $sisa $satuan', style: sisaStyle),
                        if (sisaRaw < 0)
                          Text(
                            'Minus ${sisaRaw.abs()}',
                            style: TextStyle(color: Colors.red.shade700),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
