import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart' hide Batch;
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import 'models.dart';

class AppDb {
  AppDb._();

  static final AppDb instance = AppDb._();
  static const _dbName = 'pos.db';
  static const _dbVersion = 7;

  Database? _db;
  bool? _hasLegacyHargaColumn;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    final path = await _resolveDbPath();
    final factory = kIsWeb ? databaseFactoryFfiWeb : databaseFactory;
    return factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: _dbVersion,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: (db, version) async {
          await _createSchema(db);
        },
        onUpgrade: (db, oldVersion, newVersion) async {
          if (oldVersion < _dbVersion) {
            await _createSchema(db);
            await _ensurePenjualanColumns(db);
            await _ensureBarangActiveColumn(db);
            await _ensureBatchNumberColumn(db);
            await _ensureBarangHargaDefaultColumns(db);
          }
        },
        onOpen: (db) async {
          await _detectLegacyColumns(db);
          await _ensurePenjualanColumns(db);
          await _ensureBarangActiveColumn(db);
          await _ensureBatchNumberColumn(db);
          await _ensureBarangHargaDefaultColumns(db);
        },
      ),
    );
  }

  Future<String> _resolveDbPath() async {
    if (kIsWeb) return _dbName;
    final dir = await getDatabasesPath();
    return p.join(dir, _dbName);
  }

  Future<void> _createSchema(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS supplier (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama TEXT NOT NULL,
        kontak TEXT,
        alamat TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS kategori (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama TEXT NOT NULL UNIQUE
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS barang (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama TEXT NOT NULL,
        kategori_id INTEGER NOT NULL,
        satuan TEXT NOT NULL,
        harga_supplier_default INTEGER NOT NULL DEFAULT 0,
        harga_jual_default INTEGER NOT NULL DEFAULT 0,
        is_active INTEGER NOT NULL DEFAULT 1,
        FOREIGN KEY(kategori_id) REFERENCES kategori(id) ON DELETE RESTRICT
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS batch (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        supplier_id INTEGER NOT NULL,
        tanggal INTEGER NOT NULL,
        catatan TEXT,
        status TEXT NOT NULL,
        batch_no INTEGER,
        FOREIGN KEY(supplier_id) REFERENCES supplier(id) ON DELETE RESTRICT
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS batch_item (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        batch_id INTEGER NOT NULL,
        barang_id INTEGER NOT NULL,
        harga_supplier INTEGER NOT NULL,
        harga_jual INTEGER NOT NULL,
        qty_masuk INTEGER NOT NULL,
        FOREIGN KEY(batch_id) REFERENCES batch(id) ON DELETE CASCADE,
        FOREIGN KEY(barang_id) REFERENCES barang(id) ON DELETE RESTRICT
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS penjualan (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        tanggal INTEGER NOT NULL,
        catatan TEXT,
        total INTEGER,
        bayar INTEGER,
        kembalian INTEGER
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS penjualan_item (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        penjualan_id INTEGER NOT NULL,
        batch_item_id INTEGER NOT NULL,
        qty INTEGER NOT NULL,
        harga_jual INTEGER NOT NULL,
        FOREIGN KEY(penjualan_id) REFERENCES penjualan(id) ON DELETE CASCADE,
        FOREIGN KEY(batch_item_id) REFERENCES batch_item(id) ON DELETE RESTRICT
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS retur (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        tanggal INTEGER NOT NULL,
        catatan TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS retur_item (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        retur_id INTEGER NOT NULL,
        batch_item_id INTEGER NOT NULL,
        qty INTEGER NOT NULL,
        FOREIGN KEY(retur_id) REFERENCES retur(id) ON DELETE CASCADE,
        FOREIGN KEY(batch_item_id) REFERENCES batch_item(id) ON DELETE RESTRICT
      )
    ''');
  }

  Future<void> _detectLegacyColumns(Database db) async {
    if (_hasLegacyHargaColumn != null) return;
    final columns = await db.rawQuery('PRAGMA table_info(barang)');
    _hasLegacyHargaColumn =
        columns.any((col) => col['name']?.toString() == 'harga');
  }

  Future<void> _ensurePenjualanColumns(Database db) async {
    final columns = await db.rawQuery('PRAGMA table_info(penjualan)');
    final names = columns.map((c) => c['name']?.toString()).toSet();
    if (!names.contains('total')) {
      await db.execute('ALTER TABLE penjualan ADD COLUMN total INTEGER');
    }
    if (!names.contains('bayar')) {
      await db.execute('ALTER TABLE penjualan ADD COLUMN bayar INTEGER');
    }
    if (!names.contains('kembalian')) {
      await db.execute('ALTER TABLE penjualan ADD COLUMN kembalian INTEGER');
    }
  }

  Future<void> _ensureBarangActiveColumn(Database db) async {
    final columns = await db.rawQuery('PRAGMA table_info(barang)');
    final names = columns.map((c) => c['name']?.toString()).toSet();
    if (!names.contains('is_active')) {
      await db.execute(
        'ALTER TABLE barang ADD COLUMN is_active INTEGER NOT NULL DEFAULT 1',
      );
    }
  }

  Future<void> _ensureBarangHargaDefaultColumns(Database db) async {
    final columns = await db.rawQuery('PRAGMA table_info(barang)');
    final names = columns.map((c) => c['name']?.toString()).toSet();
    if (!names.contains('harga_supplier_default')) {
      await db.execute(
        'ALTER TABLE barang ADD COLUMN harga_supplier_default INTEGER NOT NULL DEFAULT 0',
      );
    }
    if (!names.contains('harga_jual_default')) {
      await db.execute(
        'ALTER TABLE barang ADD COLUMN harga_jual_default INTEGER NOT NULL DEFAULT 0',
      );
    }
  }

  Future<void> _ensureBatchNumberColumn(Database db) async {
    final columns = await db.rawQuery('PRAGMA table_info(batch)');
    final names = columns.map((c) => c['name']?.toString()).toSet();
    if (!names.contains('batch_no')) {
      await db.execute('ALTER TABLE batch ADD COLUMN batch_no INTEGER');
    }
    await _backfillBatchNumbers(db);
  }

  Future<void> _backfillBatchNumbers(Database db) async {
    final rows = await db.rawQuery(
      'SELECT id, supplier_id, tanggal FROM batch ORDER BY supplier_id, tanggal, id',
    );
    final counter = <int, int>{};
    final batch = db.batch();
    for (final row in rows) {
      final supplierId = row['supplier_id'] as int;
      final id = row['id'] as int;
      final next = (counter[supplierId] ?? 0) + 1;
      counter[supplierId] = next;
      batch.update(
        'batch',
        {'batch_no': next},
        where: 'id = ?',
        whereArgs: [id],
      );
    }
    await batch.commit(noResult: true);
  }

  Future<bool> _hasHargaColumn(Database db) async {
    await _detectLegacyColumns(db);
    return _hasLegacyHargaColumn ?? false;
  }

  // Supplier
  Future<List<Supplier>> getAllSupplier() async {
    final db = await database;
    final rows = await db.query('supplier', orderBy: 'nama COLLATE NOCASE');
    return rows
        .map((e) => Supplier(
              id: e['id'] as int,
              nama: e['nama'] as String,
              kontak: (e['kontak'] as String?) ?? '',
              alamat: (e['alamat'] as String?) ?? '',
            ))
        .toList();
  }

  Future<int> insertSupplier(Supplier supplier) async {
    final db = await database;
    return db.insert('supplier', {
      'nama': supplier.nama,
      'kontak': supplier.kontak,
      'alamat': supplier.alamat,
    });
  }

  Future<int> updateSupplier(Supplier supplier) async {
    final db = await database;
    return db.update(
      'supplier',
      {
        'nama': supplier.nama,
        'kontak': supplier.kontak,
        'alamat': supplier.alamat,
      },
      where: 'id = ?',
      whereArgs: [supplier.id],
    );
  }

  Future<int> deleteSupplier(int id) async {
    final db = await database;
    return db.delete('supplier', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> countBatchBySupplier(int supplierId) async {
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT COUNT(*) as total FROM batch WHERE supplier_id = ?',
      [supplierId],
    );
    return (rows.first['total'] as int?) ?? 0;
  }

  // Kategori
  Future<List<Kategori>> getAllKategori() async {
    final db = await database;
    final rows = await db.query('kategori', orderBy: 'nama COLLATE NOCASE');
    return rows
        .map((e) => Kategori(id: e['id'] as int, nama: e['nama'] as String))
        .toList();
  }

  Future<int> insertKategori(String nama) async {
    final db = await database;
    return db.insert('kategori', {'nama': nama});
  }

  Future<int> updateKategori(Kategori kategori) async {
    final db = await database;
    return db.update(
      'kategori',
      {'nama': kategori.nama},
      where: 'id = ?',
      whereArgs: [kategori.id],
    );
  }

  Future<int> deleteKategori(int id) async {
    final db = await database;
    return db.delete('kategori', where: 'id = ?', whereArgs: [id]);
  }

  // Barang
  Future<List<Barang>> getAllBarang() async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT b.*, k.nama AS kategori_nama
      FROM barang b
      JOIN kategori k ON b.kategori_id = k.id
      WHERE b.is_active = 1
      ORDER BY b.nama COLLATE NOCASE
    ''');
    return rows
        .map(
          (row) => Barang(
            id: row['id'] as int,
            nama: row['nama'] as String,
            kategoriId: row['kategori_id'] as int,
            kategoriNama: row['kategori_nama'] as String,
            satuan: row['satuan'] as String,
            hargaSupplierDefault:
                (row['harga_supplier_default'] as int?) ?? 0,
            hargaJualDefault: (row['harga_jual_default'] as int?) ?? 0,
          ),
        )
        .toList();
  }

  Future<int> insertBarang(Barang barang) async {
    final db = await database;
    final data = <String, Object?>{
      'nama': barang.nama,
      'kategori_id': barang.kategoriId,
      'satuan': barang.satuan,
      'harga_supplier_default': barang.hargaSupplierDefault,
      'harga_jual_default': barang.hargaJualDefault,
      'is_active': 1,
    };
    if (await _hasHargaColumn(db)) {
      data['harga'] = 0;
    }
    return db.insert('barang', data);
  }

  Future<int> updateBarang(Barang barang) async {
    final db = await database;
    final data = <String, Object?>{
      'nama': barang.nama,
      'kategori_id': barang.kategoriId,
      'satuan': barang.satuan,
      'harga_supplier_default': barang.hargaSupplierDefault,
      'harga_jual_default': barang.hargaJualDefault,
      'is_active': 1,
    };
    if (await _hasHargaColumn(db)) {
      data['harga'] = 0;
    }
    return db.update(
      'barang',
      data,
      where: 'id = ?',
      whereArgs: [barang.id],
    );
  }

  Future<int> deleteBarang(int id) async {
    final db = await database;
    return db.delete('barang', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> deactivateBarang(int id) async {
    final db = await database;
    return db.update(
      'barang',
      {'is_active': 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> countBatchItemByBarang(int barangId) async {
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT COUNT(*) as total FROM batch_item WHERE barang_id = ?',
      [barangId],
    );
    return (rows.first['total'] as int?) ?? 0;
  }

  Future<Map<String, Object?>> getDashboardStats() async {
    final db = await database;
    final barang = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM barang WHERE is_active = 1'),
        ) ??
        0;
    final kategori = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM kategori'),
        ) ??
        0;
    final supplier = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM supplier'),
        ) ??
        0;
    final batchOpen = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM batch WHERE status = "open"'),
        ) ??
        0;

    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day)
        .millisecondsSinceEpoch;
    final end = DateTime(now.year, now.month, now.day)
        .add(const Duration(days: 1))
        .millisecondsSinceEpoch;
    final rows = await db.rawQuery('''
      SELECT COUNT(*) as total_count, IFNULL(SUM(total), 0) as total_sum
      FROM penjualan
      WHERE tanggal >= ? AND tanggal < ?
    ''', [start, end]);
    final todayCount = (rows.first['total_count'] as int?) ?? 0;
    final todaySum = (rows.first['total_sum'] as int?) ?? 0;

    return {
      'barang': barang,
      'kategori': kategori,
      'supplier': supplier,
      'batch_open': batchOpen,
      'today_count': todayCount,
      'today_sum': todaySum,
      'today_start': start,
      'today_end': end,
    };
  }

  Future<List<Map<String, Object?>>> getPenjualanByRange(
    int startEpoch,
    int endEpoch,
  ) async {
    final db = await database;
    return db.rawQuery('''
      SELECT id, total, bayar, kembalian, tanggal
      FROM penjualan
      WHERE tanggal >= ? AND tanggal < ?
      ORDER BY tanggal DESC
    ''', [startEpoch, endEpoch]);
  }

  Future<List<Map<String, Object?>>> getDailySalesSummary(int days) async {
    final db = await database;
    final now = DateTime.now();
    final startDate = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: days - 1));
    final startEpoch = startDate.millisecondsSinceEpoch;
    final endEpoch = DateTime(now.year, now.month, now.day)
        .add(const Duration(days: 1))
        .millisecondsSinceEpoch;

    final rows = await db.rawQuery('''
      SELECT date(datetime(tanggal/1000, 'unixepoch', 'localtime')) as d,
             IFNULL(SUM(total), 0) as total
      FROM penjualan
      WHERE tanggal >= ? AND tanggal < ?
      GROUP BY d
    ''', [startEpoch, endEpoch]);

    final totalsByDate = <String, int>{};
    for (final row in rows) {
      final key = row['d'] as String;
      totalsByDate[key] = (row['total'] as int?) ?? 0;
    }

    final result = <Map<String, Object?>>[];
    for (int i = 0; i < days; i++) {
      final date = startDate.add(Duration(days: i));
      final key =
          '${date.year.toString().padLeft(4, '0')}-'
          '${date.month.toString().padLeft(2, '0')}-'
          '${date.day.toString().padLeft(2, '0')}';
      result.add({
        'date': date.millisecondsSinceEpoch,
        'total': totalsByDate[key] ?? 0,
      });
    }
    return result;
  }

  // Batch
  Future<List<Batch>> getAllBatch() async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT b.*, s.nama AS supplier_nama
      FROM batch b
      JOIN supplier s ON b.supplier_id = s.id
      ORDER BY b.tanggal DESC
    ''');
    return rows
        .map(
          (row) => Batch(
            id: row['id'] as int,
            supplierId: row['supplier_id'] as int,
            supplierNama: row['supplier_nama'] as String,
            batchNo: (row['batch_no'] as int?) ?? 0,
            tanggal: DateTime.fromMillisecondsSinceEpoch(row['tanggal'] as int),
            catatan: (row['catatan'] as String?) ?? '',
            status: row['status'] as String,
          ),
        )
        .toList();
  }

  Future<int> insertBatch(Batch batch) async {
    final db = await database;
    final maxRows = await db.rawQuery(
      'SELECT MAX(batch_no) as max_no FROM batch WHERE supplier_id = ?',
      [batch.supplierId],
    );
    final nextNo = ((maxRows.first['max_no'] as int?) ?? 0) + 1;
    return db.insert('batch', {
      'supplier_id': batch.supplierId,
      'tanggal': batch.tanggal.millisecondsSinceEpoch,
      'catatan': batch.catatan,
      'status': batch.status,
      'batch_no': nextNo,
    });
  }

  Future<int> updateBatchStatus(int id, String status) async {
    final db = await database;
    return db.update(
      'batch',
      {'status': status},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<BatchItem>> getBatchItems(int batchId) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT bi.*, br.nama AS barang_nama, br.satuan AS satuan,
        IFNULL((SELECT SUM(qty) FROM penjualan_item WHERE batch_item_id = bi.id),0) AS qty_terjual,
        IFNULL((SELECT SUM(qty) FROM retur_item WHERE batch_item_id = bi.id),0) AS qty_retur
      FROM batch_item bi
      JOIN barang br ON br.id = bi.barang_id
      WHERE bi.batch_id = ?
      ORDER BY br.nama COLLATE NOCASE
    ''', [batchId]);
    return rows
        .map(
          (row) => BatchItem(
            id: row['id'] as int,
            batchId: row['batch_id'] as int,
            barangId: row['barang_id'] as int,
            barangNama: row['barang_nama'] as String,
            satuan: row['satuan'] as String,
            hargaSupplier: row['harga_supplier'] as int,
            hargaJual: row['harga_jual'] as int,
            qtyMasuk: row['qty_masuk'] as int,
            qtyTerjual: (row['qty_terjual'] as int?) ?? 0,
            qtyRetur: (row['qty_retur'] as int?) ?? 0,
          ),
        )
        .toList();
  }

  Future<List<BatchItem>> getAvailableItemsForSale() async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT bi.*, br.nama AS barang_nama, br.satuan AS satuan,
        IFNULL((SELECT SUM(qty) FROM penjualan_item WHERE batch_item_id = bi.id),0) AS qty_terjual,
        IFNULL((SELECT SUM(qty) FROM retur_item WHERE batch_item_id = bi.id),0) AS qty_retur
      FROM batch_item bi
      JOIN batch b ON b.id = bi.batch_id
      JOIN barang br ON br.id = bi.barang_id
      WHERE b.status = 'open'
        AND (bi.qty_masuk
          - IFNULL((SELECT SUM(qty) FROM penjualan_item WHERE batch_item_id = bi.id),0)
          - IFNULL((SELECT SUM(qty) FROM retur_item WHERE batch_item_id = bi.id),0)) > 0
      ORDER BY br.nama COLLATE NOCASE
    ''');
    return rows
        .map(
          (row) => BatchItem(
            id: row['id'] as int,
            batchId: row['batch_id'] as int,
            barangId: row['barang_id'] as int,
            barangNama: row['barang_nama'] as String,
            satuan: row['satuan'] as String,
            hargaSupplier: row['harga_supplier'] as int,
            hargaJual: row['harga_jual'] as int,
            qtyMasuk: row['qty_masuk'] as int,
            qtyTerjual: (row['qty_terjual'] as int?) ?? 0,
            qtyRetur: (row['qty_retur'] as int?) ?? 0,
          ),
        )
        .toList();
  }

  Future<int> insertBatchItem(BatchItem item) async {
    final db = await database;
    return db.insert('batch_item', {
      'batch_id': item.batchId,
      'barang_id': item.barangId,
      'harga_supplier': item.hargaSupplier,
      'harga_jual': item.hargaJual,
      'qty_masuk': item.qtyMasuk,
    });
  }

  // Penjualan
  Future<int> insertPenjualan(Penjualan penjualan) async {
    final db = await database;
    return db.insert('penjualan', {
      'tanggal': penjualan.tanggal.millisecondsSinceEpoch,
      'catatan': penjualan.catatan,
    });
  }

  Future<int> insertPenjualanItem(PenjualanItem item) async {
    final db = await database;
    return db.insert('penjualan_item', {
      'penjualan_id': item.penjualanId,
      'batch_item_id': item.batchItemId,
      'qty': item.qty,
      'harga_jual': item.hargaJual,
    });
  }

  // Retur
  Future<int> insertRetur(Retur retur) async {
    final db = await database;
    return db.insert('retur', {
      'tanggal': retur.tanggal.millisecondsSinceEpoch,
      'catatan': retur.catatan,
    });
  }

  Future<int> insertReturItem(ReturItem item) async {
    final db = await database;
    return db.insert('retur_item', {
      'retur_id': item.returId,
      'batch_item_id': item.batchItemId,
      'qty': item.qty,
    });
  }

  Future<void> insertPenjualanWithItem({
    required Penjualan penjualan,
    required PenjualanItem item,
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      await _ensureStockAvailable(txn, {item.batchItemId: item.qty});
      final penjualanId = await txn.insert('penjualan', {
        'tanggal': penjualan.tanggal.millisecondsSinceEpoch,
        'catatan': penjualan.catatan,
      });
      await txn.insert('penjualan_item', {
        'penjualan_id': penjualanId,
        'batch_item_id': item.batchItemId,
        'qty': item.qty,
        'harga_jual': item.hargaJual,
      });
    });
  }

  Future<void> insertPenjualanWithItems({
    required Penjualan penjualan,
    required List<PenjualanItem> items,
    required int total,
    required int bayar,
    required int kembalian,
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      final requested = <int, int>{};
      for (final item in items) {
        if (item.qty <= 0) continue;
        requested.update(
          item.batchItemId,
          (value) => value + item.qty,
          ifAbsent: () => item.qty,
        );
      }
      await _ensureStockAvailable(txn, requested);
      final penjualanId = await txn.insert('penjualan', {
        'tanggal': penjualan.tanggal.millisecondsSinceEpoch,
        'catatan': penjualan.catatan,
        'total': total,
        'bayar': bayar,
        'kembalian': kembalian,
      });
      for (final item in items) {
        await txn.insert('penjualan_item', {
          'penjualan_id': penjualanId,
          'batch_item_id': item.batchItemId,
          'qty': item.qty,
          'harga_jual': item.hargaJual,
        });
      }
    });
  }

  Future<void> _ensureStockAvailable(
    Transaction txn,
    Map<int, int> requested,
  ) async {
    for (final entry in requested.entries) {
      final batchItemId = entry.key;
      final qty = entry.value;
      final rows = await txn.rawQuery('''
        SELECT bi.qty_masuk
          - IFNULL((SELECT SUM(qty) FROM penjualan_item WHERE batch_item_id = bi.id),0)
          - IFNULL((SELECT SUM(qty) FROM retur_item WHERE batch_item_id = bi.id),0)
          AS sisa,
          b.status AS status,
          br.nama AS barang_nama
        FROM batch_item bi
        JOIN batch b ON b.id = bi.batch_id
        JOIN barang br ON br.id = bi.barang_id
        WHERE bi.id = ?
      ''', [batchItemId]);
      if (rows.isEmpty) {
        throw StateError('Item batch tidak ditemukan');
      }
      final row = rows.first;
      final sisa = (row['sisa'] as int?) ?? 0;
      final status = row['status'] as String? ?? '';
      final barangNama = row['barang_nama'] as String? ?? 'Barang';
      if (status != 'open') {
        throw StateError('Batch sudah ditutup untuk "$barangNama"');
      }
      if (sisa < qty) {
        throw StateError('Stok "$barangNama" tidak cukup (sisa $sisa)');
      }
    }
  }

  Future<void> insertReturWithItem({
    required Retur retur,
    required ReturItem item,
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      final returId = await txn.insert('retur', {
        'tanggal': retur.tanggal.millisecondsSinceEpoch,
        'catatan': retur.catatan,
      });
      await txn.insert('retur_item', {
        'retur_id': returId,
        'batch_item_id': item.batchItemId,
        'qty': item.qty,
      });
    });
  }

  // Reports
  Future<List<Map<String, Object?>>> reportBatch(int batchId) async {
    final db = await database;
    return db.rawQuery('''
      SELECT bi.id AS batch_item_id, br.nama AS barang_nama, br.satuan,
        bi.qty_masuk,
        IFNULL((SELECT SUM(qty) FROM penjualan_item WHERE batch_item_id = bi.id),0) AS qty_terjual,
        IFNULL((SELECT SUM(qty) FROM retur_item WHERE batch_item_id = bi.id),0) AS qty_retur,
        bi.harga_supplier, bi.harga_jual,
        b.tanggal AS batch_tanggal,
        b.batch_no AS batch_no,
        s.nama AS supplier_nama,
        b.status AS batch_status
      FROM batch_item bi
      JOIN batch b ON b.id = bi.batch_id
      JOIN supplier s ON s.id = b.supplier_id
      JOIN barang br ON br.id = bi.barang_id
      WHERE bi.batch_id = ?
      ORDER BY br.nama COLLATE NOCASE
    ''', [batchId]);
  }

  Future<List<Map<String, Object?>>> reportSupplier(
    int supplierId,
    DateTime from,
    DateTime to,
  ) async {
    final db = await database;
    final start = DateTime(from.year, from.month, from.day);
    final endExclusive = DateTime(to.year, to.month, to.day)
        .add(const Duration(days: 1));
    return db.rawQuery('''
      SELECT b.id AS batch_id, b.tanggal, br.nama AS barang_nama, br.satuan,
        bi.qty_masuk,
        IFNULL((SELECT SUM(qty) FROM penjualan_item WHERE batch_item_id = bi.id),0) AS qty_terjual,
        IFNULL((SELECT SUM(qty) FROM retur_item WHERE batch_item_id = bi.id),0) AS qty_retur,
        bi.harga_supplier, bi.harga_jual,
        b.status AS batch_status
      FROM batch b
      JOIN batch_item bi ON bi.batch_id = b.id
      JOIN barang br ON br.id = bi.barang_id
      WHERE b.supplier_id = ? AND b.tanggal >= ? AND b.tanggal < ?
      ORDER BY b.tanggal DESC
    ''', [
      supplierId,
      start.millisecondsSinceEpoch,
      endExclusive.millisecondsSinceEpoch,
    ]);
  }

  Future<List<Map<String, Object?>>> reportRange(
    DateTime from,
    DateTime to,
  ) async {
    final db = await database;
    final start = DateTime(from.year, from.month, from.day);
    final endExclusive = DateTime(to.year, to.month, to.day)
        .add(const Duration(days: 1));
    return db.rawQuery('''
      SELECT b.id AS batch_id, s.nama AS supplier_nama, b.tanggal,
        br.nama AS barang_nama, br.satuan,
        bi.qty_masuk,
        IFNULL((SELECT SUM(qty) FROM penjualan_item WHERE batch_item_id = bi.id),0) AS qty_terjual,
        IFNULL((SELECT SUM(qty) FROM retur_item WHERE batch_item_id = bi.id),0) AS qty_retur,
        bi.harga_supplier, bi.harga_jual,
        b.status AS batch_status
      FROM batch b
      JOIN supplier s ON s.id = b.supplier_id
      JOIN batch_item bi ON bi.batch_id = b.id
      JOIN barang br ON br.id = bi.barang_id
      WHERE b.tanggal >= ? AND b.tanggal < ?
      ORDER BY b.tanggal DESC
    ''', [start.millisecondsSinceEpoch, endExclusive.millisecondsSinceEpoch]);
  }

  Future<List<Map<String, Object?>>> getPenjualanHistory() async {
    final db = await database;
    return db.query(
      'penjualan',
      orderBy: 'tanggal DESC',
    );
  }

  Future<Map<String, Object?>?> getPenjualanHeader(int id) async {
    final db = await database;
    final rows = await db.query(
      'penjualan',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first;
  }

  Future<List<Map<String, Object?>>> getPenjualanItems(int penjualanId) async {
    final db = await database;
    return db.rawQuery('''
      SELECT br.nama AS barang_nama, br.satuan,
        bi.harga_supplier,
        pi.qty, pi.harga_jual,
        (pi.qty * pi.harga_jual) AS total
      FROM penjualan_item pi
      JOIN batch_item bi ON bi.id = pi.batch_item_id
      JOIN barang br ON br.id = bi.barang_id
      WHERE pi.penjualan_id = ?
      ORDER BY br.nama COLLATE NOCASE
    ''', [penjualanId]);
  }

  Future<void> deletePenjualanWithItems(int penjualanId) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete(
        'penjualan_item',
        where: 'penjualan_id = ?',
        whereArgs: [penjualanId],
      );
      await txn.delete(
        'penjualan',
        where: 'id = ?',
        whereArgs: [penjualanId],
      );
    });
  }

  Future<List<Map<String, Object?>>> getStockSummary() async {
    final db = await database;
    return db.rawQuery('''
      SELECT br.id AS barang_id, br.nama AS barang_nama, br.satuan,
        IFNULL(SUM(bi.qty_masuk),0) AS qty_masuk,
        IFNULL(SUM(pi.qty),0) AS qty_terjual,
        IFNULL(SUM(ri.qty),0) AS qty_retur
      FROM barang br
      LEFT JOIN batch_item bi ON bi.barang_id = br.id
      LEFT JOIN penjualan_item pi ON pi.batch_item_id = bi.id
      LEFT JOIN retur_item ri ON ri.batch_item_id = bi.id
      GROUP BY br.id
      ORDER BY br.nama COLLATE NOCASE
    ''');
  }
}
