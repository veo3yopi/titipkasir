import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/kategori_provider.dart';
import '../../providers/barang_provider.dart';

class KategoriPage extends StatelessWidget {
  const KategoriPage({super.key, this.drawer});

  final Widget? drawer;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<KategoriProvider>();
    final barangProvider = context.watch<BarangProvider>();
    final usedMap = <int, int>{};
    for (final item in barangProvider.items) {
      usedMap[item.kategoriId] = (usedMap[item.kategoriId] ?? 0) + 1;
    }

    return Scaffold(
      drawer: drawer,
      appBar: AppBar(title: const Text('Kategori')),
      body: Column(
        children: [
          if (provider.isLoading) const LinearProgressIndicator(),
          if (provider.error != null)
            _ErrorBanner(message: provider.error!),
          Expanded(
            child: provider.items.isEmpty
                ? const Center(child: Text('Belum ada kategori.'))
                : ListView.separated(
                    padding: const EdgeInsets.all(12),
                    itemCount: provider.items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final kategori = provider.items[index];
                      final usedCount = usedMap[kategori.id ?? 0] ?? 0;
                      return Card(
                        child: ListTile(
                          title: Text(kategori.nama),
                          subtitle: Text('Dipakai: $usedCount barang'),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit_outlined),
                                onPressed: () async {
                                  final name = await _showKategoriDialog(
                                    context,
                                    title: 'Edit Kategori',
                                    initialValue: kategori.nama,
                                  );
                                  if (name == null) return;
                                  final error = await provider.update(
                                    kategori.copyWith(nama: name),
                                  );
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
                                  if (usedCount > 0) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Kategori masih dipakai $usedCount barang.',
                                        ),
                                      ),
                                    );
                                    return;
                                  }
                                  final confirmed = await showDialog<bool>(
                                    context: context,
                                    builder: (context) => AlertDialog(
                                      title: const Text('Hapus kategori?'),
                                      content: Text(
                                        'Hapus kategori "${kategori.nama}"?',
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
                                  final error = await provider.remove(kategori);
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
          final name = await _showKategoriDialog(
            context,
            title: 'Tambah Kategori',
          );
          if (name == null) return;
          final error = await provider.add(name);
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

Future<String?> _showKategoriDialog(
  BuildContext context, {
  required String title,
  String? initialValue,
}) async {
  final controller = TextEditingController(text: initialValue ?? '');
  final isValid = ValueNotifier<bool>(controller.text.trim().isNotEmpty);
  void listener() {
    final valid = controller.text.trim().isNotEmpty;
    if (valid != isValid.value) {
      isValid.value = valid;
    }
  }

  controller.addListener(listener);
  final result = await showDialog<String?>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: controller,
        decoration: const InputDecoration(
          labelText: 'Nama kategori',
          border: OutlineInputBorder(),
        ),
        autofocus: true,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: const Text('Batal'),
        ),
        ValueListenableBuilder<bool>(
          valueListenable: isValid,
          builder: (context, valid, _) => FilledButton(
            onPressed: valid
                ? () => Navigator.of(context).pop(controller.text.trim())
                : null,
            child: const Text('Simpan'),
          ),
        ),
      ],
    ),
  );
  controller.removeListener(listener);
  isValid.dispose();
  WidgetsBinding.instance.addPostFrameCallback((_) {
    controller.dispose();
  });
  if (result == null || result.isEmpty) return null;
  return result;
}
