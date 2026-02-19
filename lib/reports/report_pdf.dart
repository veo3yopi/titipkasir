import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:flutter/services.dart';

import '../utils/currency.dart';

class _PdfFonts {
  const _PdfFonts({required this.regular, required this.bold});

  final pw.Font regular;
  final pw.Font bold;
}

Future<_PdfFonts>? _cachedFonts;

Future<_PdfFonts> _loadFonts() {
  _cachedFonts ??= () async {
    final regular = pw.Font.ttf(
      await rootBundle.load('assets/fonts/NotoSans-Regular.ttf'),
    );
    final bold = pw.Font.ttf(
      await rootBundle.load('assets/fonts/NotoSans-Bold.ttf'),
    );
    return _PdfFonts(regular: regular, bold: bold);
  }();
  return _cachedFonts!;
}

Future<pw.Document> _createDocument() async {
  final fonts = await _loadFonts();
  final theme = pw.ThemeData.withFont(
    base: fonts.regular,
    bold: fonts.bold,
  );
  return pw.Document(theme: theme);
}

Future<Uint8List> pdfBatch(
  int batchId,
  List<Map<String, Object?>> rows, {
  required int biayaOperasional,
}) async {
  final doc = await _createDocument();
  final headers = [
    'No',
    'Varian',
    'Masuk',
    'Terjual',
    'Sisa',
    'Harga Supplier',
    'Harga Jual',
    'Total Supplier',
    'Total Jual',
    'Komisi',
  ];
  final data = <List<String>>[];
  var totalTerjual = 0;
  var totalMasuk = 0;
  var totalSisa = 0;
  var totalKomisi = 0;
  var totalPenjualan = 0;
  var totalSupplierSum = 0;
  var index = 0;
  for (final row in rows) {
    index += 1;
    final qtyMasuk = row['qty_masuk'] as int;
    final qtyTerjual = row['qty_terjual'] as int;
    final qtyRetur = row['qty_retur'] as int;
    final hargaSupplier = row['harga_supplier'] as int;
    final hargaJual = row['harga_jual'] as int;
    final sisaRaw = qtyMasuk - qtyTerjual - qtyRetur;
    final totalSupplier = qtyTerjual * hargaSupplier;
    final total = qtyTerjual * hargaJual;
    final komisi = (hargaJual - hargaSupplier) * qtyTerjual;
    totalMasuk += qtyMasuk;
    totalTerjual += qtyTerjual;
    totalSisa += sisaRaw;
    totalKomisi += komisi;
    totalPenjualan += total;
    totalSupplierSum += totalSupplier;
    data.add([
      index.toString(),
      row['barang_nama'].toString(),
      qtyMasuk.toString(),
      qtyTerjual.toString(),
      sisaRaw.toString(),
      formatRupiah(hargaSupplier),
      formatRupiah(hargaJual),
      formatRupiah(totalSupplier),
      formatRupiah(total),
      formatRupiah(komisi),
    ]);
  }
  data.add([
    'TOTAL',
    '',
    totalMasuk.toString(),
    totalTerjual.toString(),
    totalSisa.toString(),
    '',
    '',
    formatRupiah(totalSupplierSum),
    formatRupiah(totalPenjualan),
    formatRupiah(totalKomisi),
  ]);

  final batchTanggal = rows.isNotEmpty
      ? DateTime.fromMillisecondsSinceEpoch(
          rows.first['batch_tanggal'] as int,
        )
      : DateTime.now();

  const days = 1;
  final biayaOperasionalTotal = biayaOperasional * days;

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4.landscape,
      build: (context) => [
        pw.Text('JB Ciloseh/Lanud',
            style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 4),
        pw.Text('Laporan Batch • ${_batchLabelFromRows(rows)}'),
        pw.Text('Periode: ${_fmtDateLong(batchTanggal)}'),
        pw.SizedBox(height: 6),
        _buildReportTable(headers, data),
        pw.SizedBox(height: 8),
        _buildSummaryTable(
          rows: [
            _SummaryRow('Total Masuk', totalMasuk.toString()),
            _SummaryRow('Total Terjual', totalTerjual.toString()),
            _SummaryRow('Total Supplier', formatRupiah(totalSupplierSum)),
            _SummaryRow('Total Penjualan', formatRupiah(totalPenjualan)),
            _SummaryRow('Komisi Bersih', formatRupiah(totalKomisi)),
            _SummaryRow('Sisa', '$totalSisa'),
            _SummaryRow(
              'Biaya Operasional ($days hari)',
              formatRupiah(biayaOperasionalTotal),
            ),
            _SummaryRow(
              'Total Pembayaran (Supplier)',
              formatRupiah(
                _clampNonNegative(totalSupplierSum - biayaOperasionalTotal),
              ),
              isEmphasis: true,
            ),
          ],
        ),
      ],
    ),
  );
  return doc.save();
}

Future<Uint8List> pdfBatchNoProfit(
  int batchId,
  List<Map<String, Object?>> rows, {
  required int biayaOperasional,
}) async {
  final doc = await _createDocument();
  final headers = [
    'No',
    'Varian',
    'Masuk',
    'Terjual',
    'Sisa',
    'Harga',
    'Total',
  ];
  final data = <List<String>>[];
  var totalTerjual = 0;
  var totalMasuk = 0;
  var totalSisa = 0;
  var totalPenjualan = 0;
  var index = 0;
  for (final row in rows) {
    index += 1;
    final qtyMasuk = row['qty_masuk'] as int;
    final qtyTerjual = row['qty_terjual'] as int;
    final qtyRetur = row['qty_retur'] as int;
    final hargaSupplier = row['harga_supplier'] as int;
    final sisaRaw = qtyMasuk - qtyTerjual - qtyRetur;
    final total = qtyTerjual * hargaSupplier;
    totalMasuk += qtyMasuk;
    totalTerjual += qtyTerjual;
    totalSisa += sisaRaw;
    totalPenjualan += total;
    data.add([
      index.toString(),
      row['barang_nama'].toString(),
      qtyMasuk.toString(),
      qtyTerjual.toString(),
      sisaRaw.toString(),
      formatRupiah(hargaSupplier),
      formatRupiah(total),
    ]);
  }
  data.add([
    'TOTAL',
    '',
    totalMasuk.toString(),
    totalTerjual.toString(),
    totalSisa.toString(),
    '',
    formatRupiah(totalPenjualan),
  ]);

  final batchTanggal = rows.isNotEmpty
      ? DateTime.fromMillisecondsSinceEpoch(
          rows.first['batch_tanggal'] as int,
        )
      : DateTime.now();

  const days = 1;
  final biayaOperasionalTotal = biayaOperasional * days;

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4.landscape,
      build: (context) => [
        pw.Text('JB Ciloseh/Lanud',
            style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 4),
        pw.Text('Laporan Batch • ${_batchLabelFromRows(rows)}'),
        pw.Text('Periode: ${_fmtDateLong(batchTanggal)}'),
        pw.SizedBox(height: 6),
        _buildReportTable(headers, data),
        pw.SizedBox(height: 8),
        _buildSummaryTable(
          rows: [
            _SummaryRow('Total Masuk', totalMasuk.toString()),
            _SummaryRow('Total Terjual', totalTerjual.toString()),
            _SummaryRow('Total Supplier', formatRupiah(totalPenjualan)),
            _SummaryRow('Sisa', '$totalSisa'),
            _SummaryRow(
              'Biaya Operasional ($days hari)',
              formatRupiah(biayaOperasionalTotal),
            ),
            _SummaryRow(
              'Total Pembayaran (Supplier)',
              formatRupiah(
                _clampNonNegative(totalPenjualan - biayaOperasionalTotal),
              ),
              isEmphasis: true,
            ),
          ],
        ),
      ],
    ),
  );
  return doc.save();
}

Future<Uint8List> pdfSupplier(
  int supplierId,
  DateTime from,
  DateTime to,
  List<Map<String, Object?>> rows, {
  required int biayaOperasionalPerHari,
  String? supplierName,
}) async {
  final doc = await _createDocument();
  final headers = [
    'No',
    'Varian',
    'Masuk',
    'Terjual',
    'Sisa',
    'Harga Supplier',
    'Harga Jual',
    'Total Supplier',
    'Total Jual',
    'Komisi',
  ];
  final data = <List<String>>[];
  var totalTerjual = 0;
  var totalMasuk = 0;
  var totalSisa = 0;
  var totalKomisi = 0;
  var totalPenjualan = 0;
  var totalSupplierSum = 0;
  var index = 0;
  for (final row in rows) {
    index += 1;
    final qtyMasuk = row['qty_masuk'] as int;
    final qtyTerjual = row['qty_terjual'] as int;
    final qtyRetur = row['qty_retur'] as int;
    final hargaSupplier = row['harga_supplier'] as int;
    final hargaJual = row['harga_jual'] as int;
    final sisaRaw = qtyMasuk - qtyTerjual - qtyRetur;
    final totalSupplier = qtyTerjual * hargaSupplier;
    final total = qtyTerjual * hargaJual;
    final komisi = (hargaJual - hargaSupplier) * qtyTerjual;
    totalMasuk += qtyMasuk;
    totalTerjual += qtyTerjual;
    totalSisa += sisaRaw;
    totalKomisi += komisi;
    totalPenjualan += total;
    totalSupplierSum += totalSupplier;
    data.add([
      index.toString(),
      row['barang_nama'].toString(),
      qtyMasuk.toString(),
      qtyTerjual.toString(),
      sisaRaw.toString(),
      formatRupiah(hargaSupplier),
      formatRupiah(hargaJual),
      formatRupiah(totalSupplier),
      formatRupiah(total),
      formatRupiah(komisi),
    ]);
  }
  data.add([
    'TOTAL',
    '',
    totalMasuk.toString(),
    totalTerjual.toString(),
    totalSisa.toString(),
    '',
    '',
    formatRupiah(totalSupplierSum),
    formatRupiah(totalPenjualan),
    formatRupiah(totalKomisi),
  ]);
  final days = _calcDaysInclusive(from, to);
  final biayaOperasional = biayaOperasionalPerHari * days;

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4.landscape,
      build: (context) => [
        pw.Text('JB Ciloseh/Lanud',
            style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 4),
        pw.Text(
          supplierName == null || supplierName.trim().isEmpty
              ? 'Laporan Supplier #$supplierId'
              : 'Laporan Supplier • ${supplierName.trim()}',
        ),
        pw.Text('Periode: ${_fmtDateLong(from)} - ${_fmtDateLong(to)}'),
        pw.SizedBox(height: 6),
        _buildReportTable(headers, data),
        pw.SizedBox(height: 8),
        _buildSummaryTable(
          rows: [
            _SummaryRow('Total Masuk', totalMasuk.toString()),
            _SummaryRow('Total Terjual', totalTerjual.toString()),
            _SummaryRow('Total Supplier', formatRupiah(totalSupplierSum)),
            _SummaryRow('Total Penjualan', formatRupiah(totalPenjualan)),
            _SummaryRow('Komisi Bersih', formatRupiah(totalKomisi)),
            _SummaryRow('Sisa', '$totalSisa'),
            _SummaryRow(
              'Biaya Operasional',
              formatRupiah(biayaOperasional),
            ),
            _SummaryRow(
              'Total Pembayaran (Supplier)',
              formatRupiah(
                _clampNonNegative(totalSupplierSum - biayaOperasional),
              ),
              isEmphasis: true,
            ),
          ],
        ),
      ],
    ),
  );
  return doc.save();
}

Future<Uint8List> pdfSupplierNoProfit(
  int supplierId,
  DateTime from,
  DateTime to,
  List<Map<String, Object?>> rows, {
  required int biayaOperasionalPerHari,
  String? supplierName,
}) async {
  final doc = await _createDocument();
  final headers = [
    'No',
    'Varian',
    'Masuk',
    'Terjual',
    'Sisa',
    'Harga',
    'Total',
  ];
  final data = <List<String>>[];
  var totalTerjual = 0;
  var totalMasuk = 0;
  var totalSisa = 0;
  var totalPenjualan = 0;
  var index = 0;
  for (final row in rows) {
    index += 1;
    final qtyMasuk = row['qty_masuk'] as int;
    final qtyTerjual = row['qty_terjual'] as int;
    final qtyRetur = row['qty_retur'] as int;
    final hargaJual = row['harga_jual'] as int;
    final sisaRaw = qtyMasuk - qtyTerjual - qtyRetur;
    final total = qtyTerjual * hargaJual;
    totalMasuk += qtyMasuk;
    totalTerjual += qtyTerjual;
    totalSisa += sisaRaw;
    totalPenjualan += total;
    data.add([
      index.toString(),
      row['barang_nama'].toString(),
      qtyMasuk.toString(),
      qtyTerjual.toString(),
      sisaRaw.toString(),
      formatRupiah(hargaJual),
      formatRupiah(total),
    ]);
  }
  data.add([
    'TOTAL',
    '',
    totalMasuk.toString(),
    totalTerjual.toString(),
    totalSisa.toString(),
    '',
    formatRupiah(totalPenjualan),
  ]);
  final days = _calcDaysInclusive(from, to);
  final biayaOperasional = biayaOperasionalPerHari * days;

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4.landscape,
      build: (context) => [
        pw.Text('JB Ciloseh/Lanud',
            style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 4),
        pw.Text(
          supplierName == null || supplierName.trim().isEmpty
              ? 'Laporan Supplier #$supplierId'
              : 'Laporan Supplier • ${supplierName.trim()}',
        ),
        pw.Text('Periode: ${_fmtDateLong(from)} - ${_fmtDateLong(to)}'),
        pw.SizedBox(height: 6),
        _buildReportTable(headers, data),
        pw.SizedBox(height: 8),
        _buildSummaryTable(
          rows: [
            _SummaryRow('Total Masuk', totalMasuk.toString()),
            _SummaryRow('Total Terjual', totalTerjual.toString()),
            _SummaryRow('Total Supplier', formatRupiah(totalPenjualan)),
            _SummaryRow('Sisa', '$totalSisa'),
            _SummaryRow(
              'Biaya Operasional',
              formatRupiah(biayaOperasional),
            ),
            _SummaryRow(
              'Total Pembayaran (Supplier)',
              formatRupiah(
                _clampNonNegative(totalPenjualan - biayaOperasional),
              ),
              isEmphasis: true,
            ),
          ],
        ),
      ],
    ),
  );
  return doc.save();
}

Future<Uint8List> pdfRange(
  DateTime from,
  DateTime to,
  List<Map<String, Object?>> rows, {
  required int biayaOperasionalPerHari,
  String? supplierName,
}) async {
  final doc = await _createDocument();
  final headers = [
    'No',
    'Varian',
    'Masuk',
    'Terjual',
    'Sisa',
    'Harga Supplier',
    'Harga Jual',
    'Total Supplier',
    'Total Jual',
    'Komisi',
  ];
  final data = <List<String>>[];
  var totalTerjual = 0;
  var totalMasuk = 0;
  var totalSisa = 0;
  var totalKomisi = 0;
  var totalPenjualan = 0;
  var totalSupplierSum = 0;
  var index = 0;
  for (final row in rows) {
    index += 1;
    final qtyMasuk = row['qty_masuk'] as int;
    final qtyTerjual = row['qty_terjual'] as int;
    final qtyRetur = row['qty_retur'] as int;
    final hargaSupplier = row['harga_supplier'] as int;
    final hargaJual = row['harga_jual'] as int;
    final sisaRaw = qtyMasuk - qtyTerjual - qtyRetur;
    final totalSupplier = qtyTerjual * hargaSupplier;
    final total = qtyTerjual * hargaJual;
    final komisi = (hargaJual - hargaSupplier) * qtyTerjual;
    totalMasuk += qtyMasuk;
    totalTerjual += qtyTerjual;
    totalSisa += sisaRaw;
    totalKomisi += komisi;
    totalPenjualan += total;
    totalSupplierSum += totalSupplier;
    data.add([
      index.toString(),
      row['barang_nama'].toString(),
      qtyMasuk.toString(),
      qtyTerjual.toString(),
      sisaRaw.toString(),
      formatRupiah(hargaSupplier),
      formatRupiah(hargaJual),
      formatRupiah(totalSupplier),
      formatRupiah(total),
      formatRupiah(komisi),
    ]);
  }
  data.add([
    'TOTAL',
    '',
    totalMasuk.toString(),
    totalTerjual.toString(),
    totalSisa.toString(),
    '',
    '',
    formatRupiah(totalSupplierSum),
    formatRupiah(totalPenjualan),
    formatRupiah(totalKomisi),
  ]);
  final days = _calcDaysInclusive(from, to);
  final biayaOperasional = biayaOperasionalPerHari * days;

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4.landscape,
      build: (context) => [
        pw.Text('JB Ciloseh/Lanud',
            style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 4),
        pw.Text(
          supplierName == null || supplierName.trim().isEmpty
              ? 'Laporan Range'
              : 'Laporan Range • ${supplierName.trim()}',
        ),
        pw.Text('Periode: ${_fmtDateLong(from)} - ${_fmtDateLong(to)}'),
        pw.SizedBox(height: 6),
        _buildReportTable(headers, data),
        pw.SizedBox(height: 8),
        _buildSummaryTable(
          rows: [
            _SummaryRow('Total Masuk', totalMasuk.toString()),
            _SummaryRow('Total Terjual', totalTerjual.toString()),
            _SummaryRow('Total Supplier', formatRupiah(totalSupplierSum)),
            _SummaryRow('Total Penjualan', formatRupiah(totalPenjualan)),
            _SummaryRow('Komisi Bersih', formatRupiah(totalKomisi)),
            _SummaryRow('Sisa', '$totalSisa'),
            _SummaryRow(
              'Biaya Operasional',
              formatRupiah(biayaOperasional),
            ),
            _SummaryRow(
              'Total Pembayaran (Supplier)',
              formatRupiah(
                _clampNonNegative(totalSupplierSum - biayaOperasional),
              ),
              isEmphasis: true,
            ),
          ],
        ),
      ],
    ),
  );
  return doc.save();
}

Future<Uint8List> pdfRangeNoProfit(
  DateTime from,
  DateTime to,
  List<Map<String, Object?>> rows, {
  required int biayaOperasionalPerHari,
  String? supplierName,
}) async {
  final doc = await _createDocument();
  final headers = [
    'No',
    'Varian',
    'Masuk',
    'Terjual',
    'Sisa',
    'Harga',
    'Total',
  ];
  final data = <List<String>>[];
  var totalTerjual = 0;
  var totalMasuk = 0;
  var totalSisa = 0;
  var totalPenjualan = 0;
  var index = 0;
  for (final row in rows) {
    index += 1;
    final qtyMasuk = row['qty_masuk'] as int;
    final qtyTerjual = row['qty_terjual'] as int;
    final qtyRetur = row['qty_retur'] as int;
    final hargaJual = row['harga_jual'] as int;
    final sisaRaw = qtyMasuk - qtyTerjual - qtyRetur;
    final total = qtyTerjual * hargaJual;
    totalMasuk += qtyMasuk;
    totalTerjual += qtyTerjual;
    totalSisa += sisaRaw;
    totalPenjualan += total;
    data.add([
      index.toString(),
      row['barang_nama'].toString(),
      qtyMasuk.toString(),
      qtyTerjual.toString(),
      sisaRaw.toString(),
      formatRupiah(hargaJual),
      formatRupiah(total),
    ]);
  }
  data.add([
    'TOTAL',
    '',
    totalMasuk.toString(),
    totalTerjual.toString(),
    totalSisa.toString(),
    '',
    formatRupiah(totalPenjualan),
  ]);
  final days = _calcDaysInclusive(from, to);
  final biayaOperasional = biayaOperasionalPerHari * days;

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4.landscape,
      build: (context) => [
        pw.Text('JB Ciloseh/Lanud',
            style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 4),
        pw.Text(
          supplierName == null || supplierName.trim().isEmpty
              ? 'Laporan Range'
              : 'Laporan Range • ${supplierName.trim()}',
        ),
        pw.Text('Periode: ${_fmtDateLong(from)} - ${_fmtDateLong(to)}'),
        pw.SizedBox(height: 6),
        _buildReportTable(headers, data),
        pw.SizedBox(height: 8),
        _buildSummaryTable(
          rows: [
            _SummaryRow('Total Masuk', totalMasuk.toString()),
            _SummaryRow('Total Terjual', totalTerjual.toString()),
            _SummaryRow('Total Supplier', formatRupiah(totalPenjualan)),
            _SummaryRow('Sisa', '$totalSisa'),
            _SummaryRow(
              'Biaya Operasional',
              formatRupiah(biayaOperasional),
            ),
            _SummaryRow(
              'Total Pembayaran (Supplier)',
              formatRupiah(
                _clampNonNegative(totalPenjualan - biayaOperasional),
              ),
              isEmphasis: true,
            ),
          ],
        ),
      ],
    ),
  );
  return doc.save();
}

String _fmtDateLong(DateTime date) {
  return DateFormat('dd MMM yyyy', 'id_ID').format(date);
}

String _batchLabelFromRows(List<Map<String, Object?>> rows) {
  if (rows.isEmpty) return 'Batch';
  final batchNo = (rows.first['batch_no'] as int?) ?? 0;
  final supplier = (rows.first['supplier_nama'] as String?) ?? '';
  return 'Batch $batchNo ($supplier)';
}

int _calcDaysInclusive(DateTime from, DateTime to) {
  final start = DateTime(from.year, from.month, from.day);
  final end = DateTime(to.year, to.month, to.day);
  final diff = end.difference(start).inDays;
  return diff < 0 ? 0 : diff + 1;
}

int _clampNonNegative(int value) {
  return value < 0 ? 0 : value;
}

pw.Widget _buildReportTable(List<String> headers, List<List<String>> data) {
  final border = pw.TableBorder.symmetric(
    inside: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
    outside: pw.BorderSide(color: PdfColors.grey400, width: 0.8),
  );

  pw.Widget cell(String text,
      {pw.TextStyle? style, pw.Alignment align = pw.Alignment.centerLeft}) {
    return pw.Container(
      alignment: align,
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: pw.Text(text, style: style ?? pw.TextStyle(fontSize: 9)),
    );
  }

  final rows = <pw.TableRow>[];

  rows.add(
    pw.TableRow(
      decoration: const pw.BoxDecoration(color: PdfColors.grey300),
      children: headers
          .map((h) => cell(
                h,
                style: pw.TextStyle(
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                ),
              ))
          .toList(),
    ),
  );

  for (var i = 0; i < data.length; i++) {
    final isTotalRow = i == data.length - 1;
    final isOdd = i.isOdd;
    rows.add(
      pw.TableRow(
        decoration: pw.BoxDecoration(
          color: isTotalRow
              ? PdfColors.yellow100
              : (isOdd ? PdfColors.grey100 : PdfColors.white),
        ),
        children: data[i]
            .map(
              (v) => cell(
                v,
                style: pw.TextStyle(
                  fontSize: 9,
                  fontWeight:
                      isTotalRow ? pw.FontWeight.bold : pw.FontWeight.normal,
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  return pw.Table(border: border, children: rows);
}

class _SummaryRow {
  const _SummaryRow(this.label, this.value, {this.isEmphasis = false});

  final String label;
  final String value;
  final bool isEmphasis;
}

pw.Widget _buildSummaryTable({required List<_SummaryRow> rows}) {
  final tableRows = <pw.TableRow>[];
  for (final row in rows) {
    tableRows.add(
      pw.TableRow(
        decoration: row.isEmphasis
            ? const pw.BoxDecoration(color: PdfColors.yellow100)
            : null,
        children: [
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: pw.Text(row.label),
          ),
          pw.Container(
            alignment: pw.Alignment.centerRight,
            padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: pw.Text(
              row.value,
              style: pw.TextStyle(
                fontWeight:
                    row.isEmphasis ? pw.FontWeight.bold : pw.FontWeight.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }

  return pw.Align(
    alignment: pw.Alignment.centerRight,
    child: pw.Container(
      width: 260,
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey400, width: 0.6),
      ),
      child: pw.Table(
        columnWidths: const {
          0: pw.FlexColumnWidth(2.2),
          1: pw.FlexColumnWidth(1.3),
        },
        children: tableRows,
      ),
    ),
  );
}
