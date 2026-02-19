import 'package:csv/csv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/reports/report_csv.dart';

List<List<dynamic>> _parseCsv(String csv) {
  return const CsvToListConverter().convert(csv);
}

void main() {
  test('csvBatch includes header and total row', () {
    final rows = [
      {
        'barang_nama': 'Item A',
        'satuan': 'pcs',
        'qty_masuk': 10,
        'qty_terjual': 7,
        'qty_retur': 1,
        'harga_supplier': 1000,
        'harga_jual': 1500,
      },
      {
        'barang_nama': 'Item B',
        'satuan': 'pcs',
        'qty_masuk': 5,
        'qty_terjual': 2,
        'qty_retur': 0,
        'harga_supplier': 2000,
        'harga_jual': 3000,
      },
    ];

    final csv = csvBatch(rows);
    final table = _parseCsv(csv);

    expect(table.first[0], 'barang');
    expect(table.last[0], 'TOTAL');
    expect(table.last[2], 15);
    expect(table.last[3], 9);
    expect(table.last[4], 5);
  });

  test('csvSupplier formats date as dd/MM/yyyy', () {
    final date = DateTime(2024, 1, 2);
    final rows = [
      {
        'batch_id': 1,
        'tanggal': date.millisecondsSinceEpoch,
        'barang_nama': 'Item A',
        'satuan': 'pcs',
        'qty_masuk': 1,
        'qty_terjual': 1,
        'qty_retur': 0,
        'harga_supplier': 1000,
        'harga_jual': 1500,
      },
    ];

    final csv = csvSupplier(rows);
    final table = _parseCsv(csv);
    expect(table[1][1], '02/01/2024');
  });

  test('csvRange includes supplier and totals', () {
    final rows = [
      {
        'batch_id': 10,
        'supplier_nama': 'Supplier A',
        'tanggal': DateTime(2024, 6, 10).millisecondsSinceEpoch,
        'barang_nama': 'Item A',
        'satuan': 'pcs',
        'qty_masuk': 8,
        'qty_terjual': 3,
        'qty_retur': 1,
        'harga_supplier': 1000,
        'harga_jual': 1500,
      },
    ];

    final csv = csvRange(rows);
    final table = _parseCsv(csv);

    expect(table[1][1], 'Supplier A');
    expect(table.last[0], 'TOTAL');
    expect(table.last[5], 8);
    expect(table.last[6], 3);
    expect(table.last[7], 4);
  });
}
