import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/batch_provider.dart';
import '../../providers/barang_provider.dart';
import '../../data/models.dart';
import '../../utils/currency.dart';
import '../widgets/rupiah_input_formatter.dart';

class BatchDetailPage extends StatefulWidget {
  const BatchDetailPage({super.key, required this.batch});

  final Batch batch;

  @override
  State<BatchDetailPage> createState() => _BatchDetailPageState();
}

class _BatchDetailPageState extends State<BatchDetailPage> {
  @override
  Widget build(BuildContext context) {
    final batchProvider = context.watch<BatchProvider>();
    final barangProvider = context.watch<BarangProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Detail Batch')),
      body: FutureBuilder<List<BatchItem>>(
        future: batchProvider.getItems(widget.batch.id!),
        builder: (context, snapshot) {
          final items = snapshot.data ?? [];
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _DetailRow(
                label: 'Batch',
                value: '${widget.batch.batchNo} (${widget.batch.supplierNama})',
              ),
              _DetailRow(label: 'Tanggal', value: _fmtDate(widget.batch.tanggal)),
              _DetailRow(label: 'Status', value: widget.batch.status),
              if (widget.batch.catatan.isNotEmpty)
                _DetailRow(label: 'Catatan', value: widget.batch.catatan),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: widget.batch.status == 'closed'
                          ? null
                          : () async {
                              final result = await _showBatchItemDialog(
                                context,
                                barangProvider.items,
                                widget.batch.id!,
                              );
                              if (!context.mounted) return;
                              if (result == null) return;
                              if (result.error != null) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(result.error!)),
                                );
                                return;
                              }
                              final error =
                                  await batchProvider.addItem(result.item!);
                              if (context.mounted && error != null) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(error)),
                                );
                                return;
                              }
                              setState(() {});
                            },
                      icon: const Icon(Icons.add),
                      label: const Text('Tambah Item'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: widget.batch.status == 'closed'
                          ? null
                          : () async {
                              final error = await batchProvider.closeBatch(widget.batch);
                              if (context.mounted && error != null) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(error)),
                                );
                              } else if (context.mounted) {
                                Navigator.of(context).pop(true);
                              }
                            },
                      icon: const Icon(Icons.lock_outline),
                      label: const Text('Tutup Batch'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text('Item Batch', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              if (snapshot.connectionState == ConnectionState.waiting)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (items.isEmpty)
                const Text('Belum ada item pada batch ini.')
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return ListTile(
                      title: Text(item.barangNama),
                      subtitle: Text(
                        'Masuk ${item.qtyMasuk} ${item.satuan} • Sisa ${item.sisa} ${item.satuan}',
                      ),
                      trailing: Text(
                        '${formatRupiah(item.hargaJual)} / ${formatRupiah(item.hargaSupplier)}',
                      ),
                    );
                  },
                ),
            ],
          );
        },
      ),
    );
  }
}

Future<_BatchItemResult?> _showBatchItemDialog(
  BuildContext context,
  List<Barang> barangList,
  int batchId,
) async {
  if (barangList.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Tambahkan barang terlebih dulu.')),
    );
    return null;
  }
  int? barangId = barangList.first.id;
  final hargaSupplier = TextEditingController();
  final hargaJual = TextEditingController();
  final qtyMasuk = TextEditingController();
  final completer = Completer<_BatchItemResult?>();
  var overrideHarga = false;
  Barang? selectedBarang;
  if (barangId != null) {
    selectedBarang = barangList.firstWhere((b) => b.id == barangId);
    hargaSupplier.text = formatRupiah(selectedBarang.hargaSupplierDefault);
    hargaJual.text = formatRupiah(selectedBarang.hargaJualDefault);
  }
  final profitListenable =
      Listenable.merge([hargaSupplier, hargaJual, qtyMasuk]);

  showGeneralDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierLabel: 'Batch Item',
    pageBuilder: (context, _, _) {
      return StatefulBuilder(
        builder: (context, setDialogState) {
          return Center(
            child: Material(
              color: Colors.transparent,
              child: AlertDialog(
                title: const Text('Tambah Item Batch'),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<int?>(
                      initialValue: barangId,
                      items: barangList
                          .map(
                            (b) => DropdownMenuItem<int?>(
                              value: b.id,
                              child: Text(b.nama),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        barangId = value;
                        if (barangId == null) return;
                        selectedBarang = barangList
                            .firstWhere((b) => b.id == barangId);
                        if (!overrideHarga) {
                          hargaSupplier.text = formatRupiah(
                            selectedBarang!.hargaSupplierDefault,
                          );
                          hargaJual.text = formatRupiah(
                            selectedBarang!.hargaJualDefault,
                          );
                        }
                        setDialogState(() {});
                      },
                      decoration: const InputDecoration(
                        labelText: 'Barang',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      value: overrideHarga,
                      title: const Text('Ubah harga'),
                      onChanged: (value) {
                        overrideHarga = value;
                        if (!overrideHarga && selectedBarang != null) {
                          hargaSupplier.text = formatRupiah(
                            selectedBarang!.hargaSupplierDefault,
                          );
                          hargaJual.text = formatRupiah(
                            selectedBarang!.hargaJualDefault,
                          );
                        }
                        setDialogState(() {});
                      },
                    ),
                    if (overrideHarga) ...[
                      const SizedBox(height: 8),
                      TextField(
                        controller: hargaSupplier,
                        keyboardType: TextInputType.number,
                        inputFormatters: [RupiahInputFormatter()],
                        decoration: const InputDecoration(
                          labelText: 'Harga Supplier',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: hargaJual,
                        keyboardType: TextInputType.number,
                        inputFormatters: [RupiahInputFormatter()],
                        decoration: const InputDecoration(
                          labelText: 'Harga Jual',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    AnimatedBuilder(
                      animation: profitListenable,
                      builder: (context, _) {
                        final hs = parseRupiah(hargaSupplier.text);
                        final hj = parseRupiah(hargaJual.text);
                        final qty = int.tryParse(qtyMasuk.text) ?? 0;
                        final selisih = hj - hs;
                        final total = selisih * (qty > 0 ? qty : 1);
                        final color = selisih >= 0
                            ? Colors.green.shade700
                            : Colors.red.shade700;
                        return Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: Theme.of(context)
                                .colorScheme
                                .surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Selisih / unit: ${formatRupiah(selisih.abs())}',
                                style: TextStyle(
                                  color: color,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Estimasi total: ${formatRupiah(total.abs())}',
                                style: TextStyle(color: color),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: qtyMasuk,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Qty Masuk',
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
                      if (barangId == null) {
                        completer.complete(null);
                        return;
                      }

                      final hs = parseRupiah(hargaSupplier.text);
                      final hj = parseRupiah(hargaJual.text);
                      final qty = int.tryParse(qtyMasuk.text) ?? 0;
                      final errorMessage = hs <= 0 || hj <= 0 || qty <= 0
                          ? 'Harga dan qty harus > 0'
                          : (hj < hs
                              ? 'Harga jual tidak boleh < harga supplier'
                              : null);

                      if (errorMessage != null) {
                        completer.complete(_BatchItemResult(error: errorMessage));
                        return;
                      }

                      final barang =
                          barangList.firstWhere((b) => b.id == barangId);
                      completer.complete(
                        _BatchItemResult(
                          item: BatchItem(
                            batchId: batchId,
                            barangId: barang.id!,
                            barangNama: barang.nama,
                            satuan: barang.satuan,
                            hargaSupplier: hs,
                            hargaJual: hj,
                            qtyMasuk: qty,
                            qtyTerjual: 0,
                            qtyRetur: 0,
                          ),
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
    },
  );

  final result = await completer.future;
  WidgetsBinding.instance.addPostFrameCallback((_) {
    hargaSupplier.dispose();
    hargaJual.dispose();
    qtyMasuk.dispose();
  });
  return result;
}

String _fmtDate(DateTime date) {
  return '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/'
      '${date.year}';
}

class _BatchItemResult {
  const _BatchItemResult({this.item, this.error});

  final BatchItem? item;
  final String? error;
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
