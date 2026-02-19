import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';

import '../data/app_db.dart';
import '../data/models.dart';

class KategoriProvider extends ChangeNotifier {
  KategoriProvider(this._db);

  final AppDb _db;
  List<Kategori> _items = [];
  bool _isLoading = false;
  String? _error;

  List<Kategori> get items => _items;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> load() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _items = await _db.getAllKategori();
    } catch (e) {
      _error = 'Gagal memuat kategori: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String?> add(String nama) async {
    final clean = nama.trim();
    if (clean.isEmpty) return 'Nama kategori wajib diisi';
    try {
      await _db.insertKategori(clean);
      await load();
      return null;
    } catch (e) {
      if (e is DatabaseException && e.isUniqueConstraintError()) {
        return 'Kategori sudah ada';
      }
      return 'Gagal menambah kategori: $e';
    }
  }

  Future<String?> update(Kategori kategori) async {
    final clean = kategori.nama.trim();
    if (clean.isEmpty) return 'Nama kategori wajib diisi';
    try {
      await _db.updateKategori(kategori.copyWith(nama: clean));
      await load();
      return null;
    } catch (e) {
      return 'Gagal memperbarui kategori: $e';
    }
  }

  Future<String?> remove(Kategori kategori) async {
    try {
      await _db.deleteKategori(kategori.id!);
      await load();
      return null;
    } catch (e) {
      return 'Gagal menghapus kategori: $e';
    }
  }
}
