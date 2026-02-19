import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';

import '../data/app_db.dart';
import '../data/models.dart';

class SupplierProvider extends ChangeNotifier {
  SupplierProvider(this._db);

  final AppDb _db;
  List<Supplier> _items = [];
  bool _isLoading = false;
  String? _error;

  List<Supplier> get items => _items;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> load() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _items = await _db.getAllSupplier();
    } catch (e) {
      _error = 'Gagal memuat supplier: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String?> add(Supplier supplier) async {
    final clean = supplier.nama.trim();
    if (clean.isEmpty) return 'Nama supplier wajib diisi';
    try {
      await _db.insertSupplier(supplier.copyWith(nama: clean));
      await load();
      return null;
    } catch (e) {
      if (e is DatabaseException && e.isUniqueConstraintError()) {
        return 'Supplier sudah ada';
      }
      return 'Gagal menambah supplier: $e';
    }
  }

  Future<String?> update(Supplier supplier) async {
    final clean = supplier.nama.trim();
    if (clean.isEmpty) return 'Nama supplier wajib diisi';
    try {
      await _db.updateSupplier(supplier.copyWith(nama: clean));
      await load();
      return null;
    } catch (e) {
      return 'Gagal memperbarui supplier: $e';
    }
  }

  Future<String?> remove(Supplier supplier) async {
    try {
      final used = await _db.countBatchBySupplier(supplier.id!);
      if (used > 0) {
        return 'Supplier masih dipakai di $used batch.';
      }
      await _db.deleteSupplier(supplier.id!);
      await load();
      return null;
    } catch (e) {
      return 'Gagal menghapus supplier: $e';
    }
  }
}
