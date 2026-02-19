import 'package:flutter/material.dart';

import '../data/app_db.dart';
import '../data/models.dart';

class TransactionProvider extends ChangeNotifier {
  TransactionProvider(this._db);

  final AppDb _db;

  Future<String?> jual({
    required BatchItem item,
    required int qty,
    String catatan = '',
  }) async {
    if (qty <= 0) return 'Qty harus > 0';
    if (qty > item.sisa) return 'Qty melebihi sisa batch';
    try {
      await _db.insertPenjualanWithItem(
        penjualan: Penjualan(tanggal: DateTime.now(), catatan: catatan),
        item: PenjualanItem(
          penjualanId: 0,
          batchItemId: item.id!,
          qty: qty,
          hargaJual: item.hargaJual,
        ),
      );
      return null;
    } on StateError catch (e) {
      return e.message;
    } catch (e) {
      return 'Gagal menyimpan penjualan: $e';
    }
  }

  Future<String?> jualBanyak({
    required List<BatchItem> items,
    required Map<int, int> qtyMap,
    required int bayar,
    String catatan = '',
  }) async {
    if (items.isEmpty) return 'Keranjang kosong';
    final penjualanItems = <PenjualanItem>[];
    var total = 0;
    for (final item in items) {
      final qty = qtyMap[item.id] ?? 0;
      if (qty <= 0) continue;
      if (qty > item.sisa) return 'Qty melebihi sisa batch';
      total += item.hargaJual * qty;
      penjualanItems.add(
        PenjualanItem(
          penjualanId: 0,
          batchItemId: item.id!,
          qty: qty,
          hargaJual: item.hargaJual,
        ),
      );
    }
    if (penjualanItems.isEmpty) return 'Keranjang kosong';
    if (bayar < total) return 'Nominal bayar kurang';
    final kembalian = bayar - total;
    try {
      await _db.insertPenjualanWithItems(
        penjualan: Penjualan(tanggal: DateTime.now(), catatan: catatan),
        items: penjualanItems,
        total: total,
        bayar: bayar,
        kembalian: kembalian,
      );
      return null;
    } on StateError catch (e) {
      return e.message;
    } catch (e) {
      return 'Gagal menyimpan penjualan: $e';
    }
  }

  Future<String?> retur({
    required BatchItem item,
    required int qty,
    String catatan = '',
  }) async {
    if (qty <= 0) return 'Qty harus > 0';
    if (qty > item.sisa) return 'Qty melebihi sisa batch';
    try {
      await _db.insertReturWithItem(
        retur: Retur(tanggal: DateTime.now(), catatan: catatan),
        item: ReturItem(
          returId: 0,
          batchItemId: item.id!,
          qty: qty,
        ),
      );
      return null;
    } on StateError catch (e) {
      return e.message;
    } catch (e) {
      return 'Gagal menyimpan retur: $e';
    }
  }
}
