import 'package:flutter/material.dart';

import '../data/app_db.dart';
import '../data/models.dart';

class BatchProvider extends ChangeNotifier {
  BatchProvider(this._db);

  final AppDb _db;
  List<Batch> _items = [];
  bool _isLoading = false;
  String? _error;

  List<Batch> get items => _items;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> load() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _items = await _db.getAllBatch();
    } catch (e) {
      _error = 'Gagal memuat batch: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String?> add(Batch batch) async {
    try {
      await _db.insertBatch(batch);
      await load();
      return null;
    } catch (e) {
      return 'Gagal menambah batch: $e';
    }
  }

  Future<String?> closeBatch(Batch batch) async {
    try {
      await _db.updateBatchStatus(batch.id!, 'closed');
      await load();
      return null;
    } catch (e) {
      return 'Gagal menutup batch: $e';
    }
  }

  Future<List<BatchItem>> getItems(int batchId) async {
    return _db.getBatchItems(batchId);
  }

  Future<List<BatchItem>> getAvailableItemsForSale() async {
    return _db.getAvailableItemsForSale();
  }

  Future<String?> addItem(BatchItem item) async {
    try {
      await _db.insertBatchItem(item);
      return null;
    } catch (e) {
      return 'Gagal menambah item batch: $e';
    }
  }
}
