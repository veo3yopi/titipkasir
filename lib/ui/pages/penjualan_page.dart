import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/batch_provider.dart';
import '../../providers/transaction_provider.dart';
import '../../data/models.dart';
import '../../utils/currency.dart';
import 'bayar_page.dart';

class PenjualanPage extends StatefulWidget {
  const PenjualanPage({super.key, this.drawer});

  final Widget? drawer;

  @override
  State<PenjualanPage> createState() => _PenjualanPageState();
}

class _PenjualanPageState extends State<PenjualanPage> {
  String _query = '';
  final Map<int, int> _cartQty = {};
  final Map<int, BatchItem> _cartItems = {};

  @override
  Widget build(BuildContext context) {
    final batchProvider = context.watch<BatchProvider>();
    final txProvider = context.read<TransactionProvider>();

    return Scaffold(
      drawer: widget.drawer,
      appBar: AppBar(
        title: const Text('Penjualan'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: const InputDecoration(
                labelText: 'Cari produk',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (value) => setState(() => _query = value),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<BatchItem>>(
              future: _loadAvailableItems(batchProvider),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final items = snapshot.data ?? [];
                final filtered = items
                    .where((item) => item.barangNama
                        .toLowerCase()
                        .contains(_query.trim().toLowerCase()))
                    .toList();
                if (filtered.isEmpty) {
                  return const Center(child: Text('Tidak ada stok untuk dijual.'));
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final item = filtered[index];
                    final initial = item.barangNama.isNotEmpty
                        ? item.barangNama[0].toUpperCase()
                        : '?';
                    return Card(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () {
                          final current = _cartQty[item.id!] ?? 0;
                          if (current >= item.sisa) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Stok ${item.barangNama} tidak cukup.',
                                ),
                                backgroundColor: Colors.red.shade700,
                              ),
                            );
                            return;
                          }
                          setState(() {
                            _cartItems[item.id!] = item;
                            _cartQty[item.id!] = current + 1;
                          });
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                '${item.barangNama} sudah masuk ke keranjang.',
                              ),
                              backgroundColor: Colors.green.shade700,
                              duration: const Duration(seconds: 1),
                            ),
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              CircleAvatar(
                                radius: 18,
                                backgroundColor: Theme.of(context)
                                    .colorScheme
                                    .surfaceContainerHighest,
                                child: Text(
                                  initial,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.barangNama,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Sisa ${item.sisa} ${item.satuan}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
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
                                      formatRupiah(item.hargaJual),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Tap untuk tambah',
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          _CartBar(
            total: _cartTotal(),
            itemCount: _cartItems.length,
            onViewCart: () => _showCartSheet(context, txProvider, batchProvider),
          ),
        ],
      ),
    );
  }

  int _cartTotal() {
    var total = 0;
    for (final entry in _cartItems.entries) {
      final item = entry.value;
      final qty = _cartQty[item.id] ?? 0;
      total += item.hargaJual * qty;
    }
    return total;
  }

  Future<void> _showCartSheet(
    BuildContext context,
    TransactionProvider txProvider,
    BatchProvider batchProvider,
  ) async {
    Map<int, int>? latestSisa;
    var isRefreshing = false;
    var didInit = false;
    var refreshedOnce = false;

    Future<void> refreshStock(void Function(void Function()) setSheetState) async {
      setSheetState(() => isRefreshing = true);
      try {
        final freshItems = await batchProvider.getAvailableItemsForSale();
        latestSisa = {
          for (final item in freshItems) item.id!: item.sisa,
        };
      } finally {
        setSheetState(() {
          isRefreshing = false;
          refreshedOnce = true;
        });
      }
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            void updateCart(void Function() fn) {
              fn();
              if (mounted) {
                setState(() {});
              }
              setSheetState(() {});
            }

            if (!didInit) {
              didInit = true;
              refreshStock(setSheetState);
            }

            return DraggableScrollableSheet(
              expand: false,
              builder: (context, controller) {
                final items = _cartItems.values.toList();
                final hasInvalidStock = latestSisa != null &&
                    items.any((item) {
                      final qty = _cartQty[item.id] ?? 0;
                      final sisa = latestSisa![item.id];
                      return sisa == null || qty > sisa;
                    });
                return Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(context)
                              .colorScheme
                              .surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.shopping_bag_outlined,
                              size: 18,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Keranjang',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color:
                                        Theme.of(context).colorScheme.primary,
                                  ),
                            ),
                            IconButton(
                              tooltip: 'Refresh stok',
                              onPressed: isRefreshing
                                  ? null
                                  : () => refreshStock(setSheetState),
                              icon: isRefreshing
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.refresh, size: 18),
                            ),
                          ],
                        ),
                      ),
                      if (refreshedOnce && hasInvalidStock)
                        Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.orange.shade50,
                              borderRadius: BorderRadius.circular(10),
                              border:
                                  Border.all(color: Colors.orange.shade200),
                            ),
                            child: Text(
                              'Stok berubah. Sesuaikan qty lalu refresh.',
                              style: TextStyle(
                                color: Colors.orange.shade800,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: items.isEmpty
                            ? const Center(child: Text('Keranjang kosong.'))
                            : ListView.separated(
                                controller: controller,
                                itemCount: items.length,
                                separatorBuilder: (_, _) =>
                                    const Divider(height: 1),
                                itemBuilder: (context, index) {
                                  final item = items[index];
                                  final qty = _cartQty[item.id] ?? 0;
                                  return ListTile(
                                    title: Text(item.barangNama),
                                    subtitle: Text(
                                        '$qty x ${formatRupiah(item.hargaJual)}'),
                                    trailing: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          icon: const Icon(
                                            Icons.remove_circle_outline,
                                          ),
                                          onPressed: () {
                                            updateCart(() {
                                              final current =
                                                  _cartQty[item.id] ?? 0;
                                              if (current <= 1) {
                                                _cartItems.remove(item.id);
                                                _cartQty.remove(item.id);
                                              } else {
                                                _cartQty[item.id!] =
                                                    current - 1;
                                              }
                                            });
                                          },
                                        ),
                                        Text(qty.toString()),
                                        IconButton(
                                          icon:
                                              const Icon(Icons.add_circle_outline),
                                          onPressed: () {
                                            updateCart(() {
                                              final current =
                                                  _cartQty[item.id] ?? 0;
                                              if (current < item.sisa) {
                                                _cartQty[item.id!] =
                                                    current + 1;
                                                _cartItems[item.id!] = item;
                                              }
                                            });
                                          },
                                        ),
                                        IconButton(
                                          icon: const Icon(Icons.delete_outline),
                                          onPressed: () {
                                            updateCart(() {
                                              _cartItems.remove(item.id);
                                              _cartQty.remove(item.id);
                                            });
                                          },
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Total',
                              style: Theme.of(context).textTheme.titleMedium),
                          Text(formatRupiah(_cartTotal()),
                              style: Theme.of(context).textTheme.titleMedium),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: items.isEmpty || hasInvalidStock
                              ? null
                              : () async {
                                  final bayar = await Navigator.of(context).push<int>(
                                    MaterialPageRoute(
                                      builder: (_) => BayarPage(total: _cartTotal()),
                                    ),
                                  );
                                  if (bayar == null) return;
                                  final error = await txProvider.jualBanyak(
                                    items: items,
                                    qtyMap: _cartQty,
                                    bayar: bayar,
                                  );
                                  if (!context.mounted) return;
                                  if (error != null) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text(error)),
                                    );
                                    return;
                                  }
                                  updateCart(() {
                                    _cartItems.clear();
                                    _cartQty.clear();
                                  });
                                  batchProvider.load();
                                  if (context.mounted) {
                                    await _showSuccessDialog(context);
                                    if (context.mounted) {
                                      Navigator.of(context).pop();
                                    }
                                  }
                                },
                          child: const Text('Bayar'),
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}

Future<void> _showSuccessDialog(BuildContext context) async {
  await showDialog<void>(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: const Text('Transaksi Berhasil'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.check_circle_outline,
              size: 56,
              color: Colors.green.shade700,
            ),
            const SizedBox(height: 12),
            const Text('Pembayaran berhasil disimpan.'),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      );
    },
  );
}

class _CartBar extends StatelessWidget {
  const _CartBar({
    required this.total,
    required this.itemCount,
    required this.onViewCart,
  });

  final int total;
  final int itemCount;
  final VoidCallback onViewCart;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Theme.of(context).colorScheme.surfaceContainerHighest,
            Theme.of(context).colorScheme.surface,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
        border: Border.all(
          color: Theme.of(context).colorScheme.outlineVariant,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Keranjang: $itemCount item'),
                Text(
                  formatRupiah(total),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
          ),
          FilledButton.icon(
            onPressed: onViewCart,
            icon: const Icon(Icons.shopping_cart_checkout),
            label: const Text('Checkout'),
          ),
        ],
      ),
    );
  }
}

Future<List<BatchItem>> _loadAvailableItems(BatchProvider provider) async {
  return provider.getAvailableItemsForSale();
}
