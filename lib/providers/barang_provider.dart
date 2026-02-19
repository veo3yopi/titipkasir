import 'package:flutter/material.dart';

import '../data/app_db.dart';
import '../data/models.dart';

class BarangProvider extends ChangeNotifier {
  BarangProvider(this._db);

  final AppDb _db;
  List<Barang> _items = [];
  bool _isLoading = false;
  String? _error;
  String _query = '';
  int? _kategoriFilterId;

  List<Barang> get items => _items;
  bool get isLoading => _isLoading;
  String? get error => _error;
  int? get kategoriFilterId => _kategoriFilterId;

  List<Barang> get filteredItems {
    final q = _query.trim().toLowerCase();
    return _items.where((item) {
      final matchQuery = q.isEmpty ||
          item.nama.toLowerCase().contains(q) ||
          item.kategoriNama.toLowerCase().contains(q);
      final matchKategori =
          _kategoriFilterId == null || item.kategoriId == _kategoriFilterId;
      return matchQuery && matchKategori;
    }).toList();
  }

  Future<void> load() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _items = await _db.getAllBarang();
    } catch (e) {
      _error = 'Gagal memuat barang: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void setQuery(String value) {
    _query = value;
    notifyListeners();
  }

  void setKategoriFilter(int? value) {
    _kategoriFilterId = value;
    notifyListeners();
  }

  Future<String?> add(Barang barang) async {
    try {
      await _db.insertBarang(barang);
      await load();
      return null;
    } catch (e) {
      return 'Gagal menambah barang: $e';
    }
  }

  Future<String?> update(Barang barang) async {
    try {
      await _db.updateBarang(barang);
      await load();
      return null;
    } catch (e) {
      return 'Gagal memperbarui barang: $e';
    }
  }

  Future<String?> remove(int id) async {
    try {
      final used = await _db.countBatchItemByBarang(id);
      if (used > 0) {
        await _db.deactivateBarang(id);
        await load();
        return 'Barang dinonaktifkan karena sudah dipakai transaksi.';
      }
      await _db.deleteBarang(id);
      await load();
      return null;
    } catch (e) {
      return 'Gagal menghapus barang: $e';
    }
  }
}
