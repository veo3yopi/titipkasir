import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/barang_provider.dart';
import '../../providers/kategori_provider.dart';
import '../../data/models.dart';
import 'barang_form_page.dart';
import 'barang_detail_page.dart';

class BarangPage extends StatelessWidget {
  const BarangPage({super.key, this.drawer});

  final Widget? drawer;

  @override
  Widget build(BuildContext context) {
    final barangProvider = context.watch<BarangProvider>();
    final kategoriProvider = context.watch<KategoriProvider>();
    final kategoriItems = kategoriProvider.items;

    Future<void> handleEdit(BuildContext context, barang) async {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => BarangFormPage(barang: barang),
        ),
      );
    }

    Future<void> handleDelete(BuildContext context, barang) async {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Hapus barang?'),
          content: Text('Hapus "${barang.nama}"?'),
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
      if (confirmed != true) return;
      final error = await barangProvider.remove(barang.id!);
      if (context.mounted && error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error)),
        );
      }
    }

    return Scaffold(
      drawer: drawer,
      appBar: AppBar(title: const Text('Barang')),
      body: CustomScrollView(
        slivers: [
          if (barangProvider.isLoading)
            const SliverToBoxAdapter(child: LinearProgressIndicator()),
          if (barangProvider.error != null)
            SliverToBoxAdapter(
              child: _ErrorBanner(message: barangProvider.error!),
            ),
          SliverPersistentHeader(
            pinned: true,
            delegate: _FilterHeaderDelegate(
              child: _BarangFilterBar(
                kategoriItems: kategoriItems,
                selectedKategoriId: barangProvider.kategoriFilterId,
                onKategoriChanged: barangProvider.setKategoriFilter,
                onQueryChanged: barangProvider.setQuery,
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 100),
            sliver: barangProvider.filteredItems.isEmpty
                ? const SliverToBoxAdapter(
                    child: Center(child: Text('Belum ada barang.')),
                  )
                : SliverList.separated(
                    itemCount: barangProvider.filteredItems.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final barang = barangProvider.filteredItems[index];
                      return Dismissible(
                        key: ValueKey('barang-${barang.id}'),
                        direction: DismissDirection.horizontal,
                        confirmDismiss: (direction) async {
                          if (direction == DismissDirection.startToEnd) {
                            await handleEdit(context, barang);
                            return false;
                          }
                          await handleDelete(context, barang);
                          return false;
                        },
                        background: _SwipeBackground(
                          color: Colors.blue.shade600,
                          icon: Icons.edit_outlined,
                          label: 'Edit',
                          alignLeft: true,
                        ),
                        secondaryBackground: _SwipeBackground(
                          color: Colors.red.shade600,
                          icon: Icons.delete_outline,
                          label: 'Hapus',
                          alignLeft: false,
                        ),
                        child: _BarangCard(
                          barang: barang,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => BarangDetailPage(barang: barang),
                              ),
                            );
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
          await Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const BarangFormPage()),
          );
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _BarangFilterBar extends StatelessWidget {
  const _BarangFilterBar({
    required this.kategoriItems,
    required this.selectedKategoriId,
    required this.onKategoriChanged,
    required this.onQueryChanged,
  });

  final List<Kategori> kategoriItems;
  final int? selectedKategoriId;
  final ValueChanged<int?> onKategoriChanged;
  final ValueChanged<String> onQueryChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Theme.of(context).colorScheme.surface,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
        child: Column(
          children: [
            TextField(
              decoration: InputDecoration(
                hintText: 'Cari barang',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Theme.of(context)
                    .colorScheme
                    .surfaceContainerHighest,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: onQueryChanged,
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<int?>(
              initialValue: selectedKategoriId,
              items: [
                const DropdownMenuItem<int?>(
                  value: null,
                  child: Text('Semua Kategori'),
                ),
                ...kategoriItems.map(
                  (item) => DropdownMenuItem<int?>(
                    value: item.id,
                    child: Text(item.nama),
                  ),
                ),
              ],
              onChanged: onKategoriChanged,
              decoration: InputDecoration(
                labelText: 'Kategori',
                filled: true,
                fillColor:
                    Theme.of(context).colorScheme.surfaceContainerHighest,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterHeaderDelegate extends SliverPersistentHeaderDelegate {
  _FilterHeaderDelegate({required this.child});

  final Widget child;

  @override
  double get minExtent => 168;

  @override
  double get maxExtent => 168;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Material(
      elevation: overlapsContent ? 2 : 0,
      child: child,
    );
  }

  @override
  bool shouldRebuild(covariant _FilterHeaderDelegate oldDelegate) {
    return oldDelegate.child != child;
  }
}

class _BarangCard extends StatelessWidget {
  const _BarangCard({required this.barang, required this.onTap});

  final Barang barang;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final initial = barang.nama.isNotEmpty ? barang.nama[0].toUpperCase() : '?';
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor:
                  Theme.of(context).colorScheme.surfaceContainerHighest,
              child: Text(
                initial,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          barang.nama,
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(context)
                              .colorScheme
                              .surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          barang.satuan,
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(
                        Icons.category_outlined,
                        size: 16,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          barang.kategoriNama,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SwipeBackground extends StatelessWidget {
  const _SwipeBackground({
    required this.color,
    required this.icon,
    required this.label,
    required this.alignLeft,
  });

  final Color color;
  final IconData icon;
  final String label;
  final bool alignLeft;

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: alignLeft ? Alignment.centerLeft : Alignment.centerRight,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: alignLeft
            ? [
                Icon(icon, color: Colors.white),
                const SizedBox(width: 8),
                Text(label, style: const TextStyle(color: Colors.white)),
              ]
            : [
                Text(label, style: const TextStyle(color: Colors.white)),
                const SizedBox(width: 8),
                Icon(icon, color: Colors.white),
              ],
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
