import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/supplier_provider.dart';
import '../../data/models.dart';

class SupplierPage extends StatelessWidget {
  const SupplierPage({super.key, this.drawer});

  final Widget? drawer;
  static final ValueNotifier<bool> _saving = ValueNotifier(false);

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SupplierProvider>();

    return Scaffold(
      drawer: drawer,
      appBar: AppBar(title: const Text('Supplier')),
      body: Column(
        children: [
          if (provider.isLoading) const LinearProgressIndicator(),
          if (provider.error != null)
            _ErrorBanner(message: provider.error!),
          ValueListenableBuilder<bool>(
            valueListenable: _saving,
            builder: (context, saving, _) => saving
                ? const LinearProgressIndicator(minHeight: 2)
                : const SizedBox.shrink(),
          ),
          Expanded(
            child: provider.items.isEmpty
                ? const Center(child: Text('Belum ada supplier.'))
                : ListView.separated(
                    padding: const EdgeInsets.all(12),
                    itemCount: provider.items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final supplier = provider.items[index];
                      return Card(
                        child: ListTile(
                          title: Text(supplier.nama),
                          subtitle: Text(supplier.kontak.isEmpty
                              ? supplier.alamat
                              : '${supplier.kontak} • ${supplier.alamat}'),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit_outlined),
                                onPressed: () async {
                                  final updated = await _showSupplierDialog(
                                    context,
                                    title: 'Edit Supplier',
                                    initial: supplier,
                                  );
                                  if (updated == null) return;
                                  final error = await provider.update(updated);
                                  if (context.mounted && error != null) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text(error)),
                                    );
                                  }
                                },
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline),
                                onPressed: () async {
                                  final confirmed = await showDialog<bool>(
                                    context: context,
                                    builder: (context) => AlertDialog(
                                      title: const Text('Hapus supplier?'),
                                      content: Text(
                                        'Hapus supplier "${supplier.nama}"?',
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.of(context).pop(false),
                                          child: const Text('Batal'),
                                        ),
                                        FilledButton(
                                          onPressed: () =>
                                              Navigator.of(context).pop(true),
                                          child: const Text('Hapus'),
                                        ),
                                      ],
                                    ),
                                  );
                                  if (confirmed != true) return;
                                  _saving.value = true;
                                  final error = await provider.remove(supplier);
                                  _saving.value = false;
                                  if (context.mounted && error != null) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text(error)),
                                    );
                                  }
                                },
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final created = await _showSupplierDialog(
            context,
            title: 'Tambah Supplier',
          );
          if (created == null) return;
          _saving.value = true;
          final error = await provider.add(created);
          _saving.value = false;
          if (context.mounted && error != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(error)),
            );
          }
        },
        icon: const Icon(Icons.add),
        label: const Text('Tambah'),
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

Future<Supplier?> _showSupplierDialog(
  BuildContext context, {
  required String title,
  Supplier? initial,
}) async {
  final namaController = TextEditingController(text: initial?.nama ?? '');
  final kontakController = TextEditingController(text: initial?.kontak ?? '');
  final alamatController = TextEditingController(text: initial?.alamat ?? '');
  final isValid = ValueNotifier<bool>(namaController.text.trim().isNotEmpty);
  final completer = Completer<Supplier?>();

  void listener() {
    final valid = namaController.text.trim().isNotEmpty;
    if (valid != isValid.value) isValid.value = valid;
  }

  namaController.addListener(listener);

  showGeneralDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierLabel: 'Supplier',
    pageBuilder: (context, _, _) {
      return Center(
        child: Material(
          color: Colors.transparent,
          child: AlertDialog(
            title: Text(title),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: namaController,
                  decoration: const InputDecoration(
                    labelText: 'Nama',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: kontakController,
                  decoration: const InputDecoration(
                    labelText: 'Kontak',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: alamatController,
                  decoration: const InputDecoration(
                    labelText: 'Alamat',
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
              ValueListenableBuilder<bool>(
                valueListenable: isValid,
                builder: (context, valid, _) => FilledButton(
                  onPressed: valid
                      ? () {
                          Navigator.of(context, rootNavigator: true).pop();
                          if (!completer.isCompleted) {
                            completer.complete(
                              Supplier(
                                id: initial?.id,
                                nama: namaController.text.trim(),
                                kontak: kontakController.text.trim(),
                                alamat: alamatController.text.trim(),
                              ),
                            );
                          }
                        }
                      : null,
                  child: const Text('Simpan'),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );

  final result = await completer.future;

  namaController.removeListener(listener);
  isValid.dispose();
  WidgetsBinding.instance.addPostFrameCallback((_) {
    namaController.dispose();
    kontakController.dispose();
    alamatController.dispose();
  });

  return result;
}
