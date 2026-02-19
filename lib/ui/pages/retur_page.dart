import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/batch_provider.dart';
import '../../providers/transaction_provider.dart';
import '../../data/models.dart';

class ReturPage extends StatelessWidget {
  const ReturPage({super.key, this.drawer});

  final Widget? drawer;

  @override
  Widget build(BuildContext context) {
    final batchProvider = context.watch<BatchProvider>();
    final txProvider = context.read<TransactionProvider>();

    return Scaffold(
      drawer: drawer,
      appBar: AppBar(title: const Text('Retur')),
      body: FutureBuilder<List<BatchItem>>(
        future: _loadAvailableItems(batchProvider),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final items = snapshot.data ?? [];
          if (items.isEmpty) {
            return const Center(child: Text('Tidak ada stok untuk retur.'));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final item = items[index];
              return Card(
                child: ListTile(
                  title: Text(item.barangNama),
                  subtitle: Text('Sisa ${item.sisa} ${item.satuan}'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () async {
                    final result = await _showTransaksiDialog(
                      context,
                      title: 'Retur Barang',
                      item: item,
                    );
                    if (!context.mounted) return;
                    if (result == null) return;
                    if (result.error != null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(result.error!)),
                      );
                      return;
                    }
                    final error = await txProvider.retur(
                      item: item,
                      qty: result.qty!,
                      catatan: result.catatan ?? '',
                    );
                    if (context.mounted && error != null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(error)),
                      );
                    } else {
                      batchProvider.load();
                    }
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}

Future<List<BatchItem>> _loadAvailableItems(BatchProvider provider) async {
  return provider.getAvailableItemsForSale();
}

Future<_TransaksiResult?> _showTransaksiDialog(
  BuildContext context, {
  required String title,
  required BatchItem item,
}) async {
  final qtyController = TextEditingController(text: item.sisa.toString());
  final catatanController = TextEditingController();
  final completer = Completer<_TransaksiResult?>();

  showGeneralDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierLabel: 'Retur',
    pageBuilder: (context, _, _) {
      return Center(
        child: Material(
          color: Colors.transparent,
          child: AlertDialog(
            title: Text(title),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(item.barangNama),
                const SizedBox(height: 8),
                TextField(
                  controller: qtyController,
                  autofocus: true,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: false),
                  decoration: InputDecoration(
                    labelText: 'Qty',
                    helperText: 'Maks ${item.sisa}',
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: catatanController,
                  decoration: const InputDecoration(
                    labelText: 'Catatan',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(context, rootNavigator: true).pop();
                  if (!completer.isCompleted) {
                    completer.complete(null);
                  }
                },
                child: const Text('Batal'),
              ),
              FilledButton(
                onPressed: () {
                  Navigator.of(context, rootNavigator: true).pop();
                  final qty = int.tryParse(qtyController.text) ?? 0;
                  if (qty <= 0) {
                    completer.complete(
                      const _TransaksiResult(error: 'Qty harus > 0'),
                    );
                    return;
                  }
                  if (qty > item.sisa) {
                    completer.complete(
                      _TransaksiResult(
                        error: 'Qty melebihi stok (${item.sisa})',
                      ),
                    );
                    return;
                  }
                  completer.complete(
                    _TransaksiResult(
                      qty: qty,
                      catatan: catatanController.text.trim(),
                    ),
                  );
                },
                child: const Text('Simpan'),
              ),
            ],
          ),
        ),
      );
    },
  );

  final result = await completer.future;
  WidgetsBinding.instance.addPostFrameCallback((_) {
    qtyController.dispose();
    catatanController.dispose();
  });
  return result;
}

class _TransaksiResult {
  const _TransaksiResult({this.qty, this.catatan, this.error});

  final int? qty;
  final String? catatan;
  final String? error;
}
