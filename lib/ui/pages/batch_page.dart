import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/batch_provider.dart';
import '../../providers/supplier_provider.dart';
import '../../data/models.dart';
import 'batch_detail_page.dart';

class BatchPage extends StatelessWidget {
  const BatchPage({super.key, this.drawer});

  final Widget? drawer;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<BatchProvider>();
    final supplierProvider = context.watch<SupplierProvider>();

    return Scaffold(
      drawer: drawer,
      appBar: AppBar(title: const Text('Batch Masuk')),
      body: Column(
        children: [
          if (provider.isLoading) const LinearProgressIndicator(),
          if (provider.error != null)
            _ErrorBanner(message: provider.error!),
          Expanded(
            child: provider.items.isEmpty
                ? const Center(child: Text('Belum ada batch.'))
                : ListView.separated(
                    padding: const EdgeInsets.all(12),
                    itemCount: provider.items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final batch = provider.items[index];
                      return Card(
                        child: ListTile(
                          title: Text(
                            'Batch ${batch.batchNo} (${batch.supplierNama}) • ${_fmtDate(batch.tanggal)}',
                          ),
                          subtitle: Text(
                            batch.status == 'open'
                                ? 'Status: Open'
                                : 'Status: Closed',
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () {
                            Navigator.of(context)
                                .push<bool>(
                                  MaterialPageRoute(
                                    builder: (_) => BatchDetailPage(batch: batch),
                                  ),
                                )
                                .then((closed) {
                                  if (!context.mounted) return;
                                  if (closed == true) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                          content: Text('Batch ditutup.')),
                                    );
                                  }
                                });
                          },
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final created = await _showBatchDialog(
            context,
            supplierProvider.items,
          );
          if (created == null) return;
          final error = await provider.add(created);
          if (context.mounted && error != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(error)),
            );
            return;
          }
          if (!context.mounted) return;
          final latest = provider.items.isNotEmpty ? provider.items.first : null;
          if (latest == null) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Batch berhasil dibuat.')),
            );
            return;
          }
          final closed = await Navigator.of(context).push<bool>(
            MaterialPageRoute(
              builder: (_) => BatchDetailPage(batch: latest),
            ),
          );
          if (closed == true && context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Batch ditutup.')),
            );
          }
        },
        backgroundColor: Theme.of(context).colorScheme.primary,
        shape: const CircleBorder(),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.red.shade50,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.red.shade200),
        ),
        child: Text(
          message,
          style: TextStyle(color: Colors.red.shade700),
        ),
      ),
    );
  }
}

Future<Batch?> _showBatchDialog(
  BuildContext context,
  List<Supplier> suppliers,
) async {
  if (suppliers.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Tambahkan supplier terlebih dulu.')),
    );
    return null;
  }
  int? supplierId = suppliers.first.id;
  final catatanController = TextEditingController();
  final completer = Completer<Batch?>();

  showGeneralDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierLabel: 'Batch',
    pageBuilder: (context, _, _) {
      return Center(
        child: Material(
          color: Colors.transparent,
          child: AlertDialog(
            title: const Text('Batch Baru'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<int?>(
                  initialValue: supplierId,
                  items: suppliers
                      .map(
                        (s) => DropdownMenuItem<int?>(
                          value: s.id,
                          child: Text(s.nama),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => supplierId = value,
                  decoration: const InputDecoration(
                    labelText: 'Supplier',
                    border: OutlineInputBorder(),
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
                  if (supplierId == null) {
                    completer.complete(null);
                    return;
                  }
                  final supplier =
                      suppliers.firstWhere((s) => s.id == supplierId);
                  completer.complete(
                    Batch(
                      supplierId: supplier.id!,
                      supplierNama: supplier.nama,
                      batchNo: 0,
                      tanggal: DateTime.now(),
                      catatan: catatanController.text.trim(),
                      status: 'open',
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
    catatanController.dispose();
  });
  return result;
}

String _fmtDate(DateTime date) {
  return '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/'
      '${date.year}';
}
