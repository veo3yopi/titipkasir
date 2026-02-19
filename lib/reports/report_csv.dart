import 'package:csv/csv.dart';

String csvBatch(List<Map<String, Object?>> rows) {
  final header = [
    'barang',
    'satuan',
    'qty_masuk',
    'qty_terjual',
    'sisa',
    'harga_supplier',
    'harga_jual',
    'komisi',
  ];
  var totalMasuk = 0;
  var totalTerjual = 0;
  var totalSisa = 0;
  var totalKomisi = 0;
  final data = rows.map((row) {
    final qtyMasuk = row['qty_masuk'] as int;
    final qtyTerjual = row['qty_terjual'] as int;
    final qtyRetur = row['qty_retur'] as int;
    final hargaSupplier = row['harga_supplier'] as int;
    final hargaJual = row['harga_jual'] as int;
    final sisaRaw = qtyMasuk - qtyTerjual - qtyRetur;
    final komisi = (hargaJual - hargaSupplier) * qtyTerjual;
    totalMasuk += qtyMasuk;
    totalTerjual += qtyTerjual;
    totalSisa += sisaRaw;
    totalKomisi += komisi;
    return [
      row['barang_nama'],
      row['satuan'],
      qtyMasuk,
      qtyTerjual,
      sisaRaw,
      hargaSupplier,
      hargaJual,
      komisi,
    ];
  }).toList();
  final totalRow = [
    'TOTAL',
    '',
    totalMasuk,
    totalTerjual,
    totalSisa,
    '',
    '',
    totalKomisi,
  ];
  return const ListToCsvConverter().convert([header, ...data, totalRow]);
}

String csvSupplier(List<Map<String, Object?>> rows) {
  final header = [
    'batch_id',
    'tanggal',
    'barang',
    'satuan',
    'qty_masuk',
    'qty_terjual',
    'sisa',
    'harga_supplier',
    'harga_jual',
    'komisi',
  ];
  var totalMasuk = 0;
  var totalTerjual = 0;
  var totalSisa = 0;
  var totalKomisi = 0;
  final data = rows.map((row) {
    final qtyMasuk = row['qty_masuk'] as int;
    final qtyTerjual = row['qty_terjual'] as int;
    final qtyRetur = row['qty_retur'] as int;
    final hargaSupplier = row['harga_supplier'] as int;
    final hargaJual = row['harga_jual'] as int;
    final sisaRaw = qtyMasuk - qtyTerjual - qtyRetur;
    final komisi = (hargaJual - hargaSupplier) * qtyTerjual;
    totalMasuk += qtyMasuk;
    totalTerjual += qtyTerjual;
    totalSisa += sisaRaw;
    totalKomisi += komisi;
    return [
      row['batch_id'],
      _fmtDate(DateTime.fromMillisecondsSinceEpoch(row['tanggal'] as int)),
      row['barang_nama'],
      row['satuan'],
      qtyMasuk,
      qtyTerjual,
      sisaRaw,
      hargaSupplier,
      hargaJual,
      komisi,
    ];
  }).toList();
  final totalRow = [
    'TOTAL',
    '',
    '',
    '',
    totalMasuk,
    totalTerjual,
    totalSisa,
    '',
    '',
    totalKomisi,
  ];
  return const ListToCsvConverter().convert([header, ...data, totalRow]);
}

String csvRange(List<Map<String, Object?>> rows) {
  final header = [
    'batch_id',
    'supplier',
    'tanggal',
    'barang',
    'satuan',
    'qty_masuk',
    'qty_terjual',
    'sisa',
    'harga_supplier',
    'harga_jual',
    'komisi',
  ];
  var totalMasuk = 0;
  var totalTerjual = 0;
  var totalSisa = 0;
  var totalKomisi = 0;
  final data = rows.map((row) {
    final qtyMasuk = row['qty_masuk'] as int;
    final qtyTerjual = row['qty_terjual'] as int;
    final qtyRetur = row['qty_retur'] as int;
    final hargaSupplier = row['harga_supplier'] as int;
    final hargaJual = row['harga_jual'] as int;
    final sisaRaw = qtyMasuk - qtyTerjual - qtyRetur;
    final komisi = (hargaJual - hargaSupplier) * qtyTerjual;
    totalMasuk += qtyMasuk;
    totalTerjual += qtyTerjual;
    totalSisa += sisaRaw;
    totalKomisi += komisi;
    return [
      row['batch_id'],
      row['supplier_nama'],
      _fmtDate(DateTime.fromMillisecondsSinceEpoch(row['tanggal'] as int)),
      row['barang_nama'],
      row['satuan'],
      qtyMasuk,
      qtyTerjual,
      sisaRaw,
      hargaSupplier,
      hargaJual,
      komisi,
    ];
  }).toList();
  final totalRow = [
    'TOTAL',
    '',
    '',
    '',
    '',
    totalMasuk,
    totalTerjual,
    totalSisa,
    '',
    '',
    totalKomisi,
  ];
  return const ListToCsvConverter().convert([header, ...data, totalRow]);
}

String _fmtDate(DateTime date) {
  return '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/'
      '${date.year}';
}
