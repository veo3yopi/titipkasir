import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/app_db.dart';
import '../../utils/currency.dart';

class PenjualanDetailPage extends StatelessWidget {
  const PenjualanDetailPage({super.key, required this.penjualanId});

  final int penjualanId;

  @override
  Widget build(BuildContext context) {
    final db = context.read<AppDb>();
    return Scaffold(
      appBar: AppBar(
        title: Text('Transaksi #$penjualanId'),
        actions: [
          IconButton(
            tooltip: 'Hapus transaksi',
            onPressed: () => _confirmDelete(context, db),
            icon: Icon(
              Icons.delete_outline,
              color: Theme.of(context).colorScheme.error,
            ),
          ),
        ],
      ),
      body: FutureBuilder<Map<String, Object?>?>(
        future: db.getPenjualanHeader(penjualanId),
        builder: (context, headerSnapshot) {
          if (headerSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final header = headerSnapshot.data;
          if (header == null) {
            return const Center(child: Text('Transaksi tidak ditemukan.'));
          }
          final total = (header['total'] as int?) ?? 0;
          final bayar = (header['bayar'] as int?) ?? 0;
          final kembalian = (header['kembalian'] as int?) ?? 0;
          final tanggal = DateTime.fromMillisecondsSinceEpoch(
            header['tanggal'] as int,
          );

          return FutureBuilder<List<Map<String, Object?>>>(
            future: db.getPenjualanItems(penjualanId),
            builder: (context, itemsSnapshot) {
              if (itemsSnapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              final items = itemsSnapshot.data ?? [];
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _InfoCard(
                    tanggal: tanggal,
                    total: total,
                    bayar: bayar,
                    kembalian: kembalian,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Item',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  ...items.map((row) {
                    final nama = row['barang_nama'] as String? ?? '-';
                    final satuan = row['satuan'] as String? ?? '';
                    final qty = (row['qty'] as int?) ?? 0;
                    final hargaJual = (row['harga_jual'] as int?) ?? 0;
                    final totalItem = (row['total'] as int?) ?? 0;
                    return Card(
                      child: ListTile(
                        title: Text(nama),
                        subtitle: Text('$qty $satuan x ${formatRupiah(hargaJual)}'),
                        trailing: Text(
                          formatRupiah(totalItem),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    );
                  }),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, AppDb db) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Transaksi?'),
        content: const Text(
          'Transaksi akan dihapus dan stok barang akan dikembalikan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (result != true) return;
    await db.deletePenjualanWithItems(penjualanId);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Transaksi dihapus.')),
    );
    Navigator.of(context).pop();
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.tanggal,
    required this.total,
    required this.bayar,
    required this.kembalian,
  });

  final DateTime tanggal;
  final int total;
  final int bayar;
  final int kembalian;

  @override
  Widget build(BuildContext context) {
    final statusColor =
        kembalian >= 0 ? Colors.green.shade700 : Colors.red.shade700;
    final statusLabel = kembalian >= 0 ? 'Lunas' : 'Kurang';
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _fmtDateTime(tanggal),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  statusLabel,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Total'),
              Text(
                formatRupiah(total),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Bayar'),
              Text(formatRupiah(bayar)),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(kembalian >= 0 ? 'Kembali' : 'Kurang'),
              Text(formatRupiah(kembalian.abs())),
            ],
          ),
        ],
      ),
    );
  }
}

String _fmtDateTime(DateTime date) {
  return '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/'
      '${date.year} ${date.hour.toString().padLeft(2, '0')}:'
      '${date.minute.toString().padLeft(2, '0')}';
}
