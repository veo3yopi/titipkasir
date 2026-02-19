import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:pos/reports/report_pdf.dart';

bool _startsWithPdf(Uint8List bytes) {
  if (bytes.length < 4) return false;
  return String.fromCharCodes(bytes.sublist(0, 4)) == '%PDF';
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await initializeDateFormatting('id_ID', null);
  });

  test('pdfBatch generates valid PDF bytes', () async {
    final rows = [
      {
        'barang_nama': 'Item A',
        'qty_masuk': 10,
        'qty_terjual': 7,
        'qty_retur': 1,
        'harga_supplier': 1000,
        'harga_jual': 1500,
        'batch_tanggal': DateTime(2024, 1, 2).millisecondsSinceEpoch,
        'batch_no': 12,
        'supplier_nama': 'Supplier A',
      },
    ];
    final bytes = await pdfBatch(12, rows, biayaOperasional: 500);
    expect(_startsWithPdf(bytes), isTrue);
  });

  test('pdfBatchNoProfit generates valid PDF bytes', () async {
    final rows = [
      {
        'barang_nama': 'Item A',
        'qty_masuk': 10,
        'qty_terjual': 7,
        'qty_retur': 1,
        'harga_supplier': 1000,
        'harga_jual': 1500,
        'batch_tanggal': DateTime(2024, 1, 2).millisecondsSinceEpoch,
        'batch_no': 12,
        'supplier_nama': 'Supplier A',
      },
    ];
    final bytes = await pdfBatchNoProfit(12, rows, biayaOperasional: 500);
    expect(_startsWithPdf(bytes), isTrue);
  });

  test('pdfSupplier generates valid PDF bytes', () async {
    final rows = [
      {
        'barang_nama': 'Item A',
        'qty_masuk': 8,
        'qty_terjual': 3,
        'qty_retur': 1,
        'harga_supplier': 1000,
        'harga_jual': 1500,
      },
    ];
    final bytes = await pdfSupplier(
      5,
      DateTime(2024, 1, 1),
      DateTime(2024, 1, 3),
      rows,
      biayaOperasionalPerHari: 200,
    );
    expect(_startsWithPdf(bytes), isTrue);
  });

  test('pdfSupplierNoProfit generates valid PDF bytes', () async {
    final rows = [
      {
        'barang_nama': 'Item A',
        'qty_masuk': 8,
        'qty_terjual': 3,
        'qty_retur': 1,
        'harga_jual': 1500,
      },
    ];
    final bytes = await pdfSupplierNoProfit(
      5,
      DateTime(2024, 1, 1),
      DateTime(2024, 1, 3),
      rows,
      biayaOperasionalPerHari: 200,
    );
    expect(_startsWithPdf(bytes), isTrue);
  });

  test('pdfRange generates valid PDF bytes', () async {
    final rows = [
      {
        'barang_nama': 'Item A',
        'qty_masuk': 8,
        'qty_terjual': 3,
        'qty_retur': 1,
        'harga_supplier': 1000,
        'harga_jual': 1500,
      },
    ];
    final bytes = await pdfRange(
      DateTime(2024, 2, 1),
      DateTime(2024, 2, 5),
      rows,
      biayaOperasionalPerHari: 200,
    );
    expect(_startsWithPdf(bytes), isTrue);
  });

  test('pdfRangeNoProfit generates valid PDF bytes', () async {
    final rows = [
      {
        'barang_nama': 'Item A',
        'qty_masuk': 8,
        'qty_terjual': 3,
        'qty_retur': 1,
        'harga_jual': 1500,
      },
    ];
    final bytes = await pdfRangeNoProfit(
      DateTime(2024, 2, 1),
      DateTime(2024, 2, 5),
      rows,
      biayaOperasionalPerHari: 200,
    );
    expect(_startsWithPdf(bytes), isTrue);
  });
}
