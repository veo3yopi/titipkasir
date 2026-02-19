import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:open_filex/open_filex.dart';
import 'package:android_intent_plus/android_intent.dart';
import 'dart:io';
import 'package:flutter/services.dart';

import '../../data/app_db.dart';
import '../../providers/batch_provider.dart';
import '../../providers/supplier_provider.dart';
import '../../reports/report_pdf.dart';
import '../../reports/report_csv.dart';
import '../widgets/file_exporter.dart';
import '../../utils/currency.dart';

class ReportPage extends StatefulWidget {
  const ReportPage({super.key, this.drawer});

  final Widget? drawer;

  @override
  State<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends State<ReportPage> {
  int? _selectedBatchId;
  int? _selectedSupplierId;
  DateTime _from = DateTime.now().subtract(const Duration(days: 30));
  DateTime _to = DateTime.now();
  final TextEditingController _biayaOperasionalController =
      TextEditingController();

  @override
  void dispose() {
    _biayaOperasionalController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final db = context.read<AppDb>();
    final batchProvider = context.watch<BatchProvider>();
    final supplierProvider = context.watch<SupplierProvider>();

    return Scaffold(
      drawer: widget.drawer,
      appBar: AppBar(title: const Text('Laporan')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _BiayaOperasionalField(controller: _biayaOperasionalController),
          const SizedBox(height: 16),
          Text('Per Batch Konsinyasi',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          DropdownButtonFormField<int?>(
            initialValue: _selectedBatchId,
            items: batchProvider.items
                .map(
                  (b) => DropdownMenuItem<int?>(
                    value: b.id,
                    child: Text(
                      'Batch ${b.batchNo} (${b.supplierNama}) • ${_fmtDate(b.tanggal)}',
                    ),
                  ),
                )
                .toList(),
            onChanged: (value) => setState(() => _selectedBatchId = value),
            decoration: const InputDecoration(
              labelText: 'Pilih Batch',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: _selectedBatchId == null
                ? null
                : () async {
                    final rows = await db.reportBatch(_selectedBatchId!);
                    final csv = csvBatch(rows);
                    final supplierName = _batchSupplierName(rows);
                    final filename =
                        'batch_${_selectedBatchId!}_${_sanitizeFileName(supplierName)}.csv';
                    final path = await saveCsvToDownload(
                      filename,
                      csv,
                    );
                    if (!context.mounted) return;
                    _showOpenFolderSnackBar(
                      context,
                      message: 'CSV tersimpan di Download: $path',
                      path: path,
                    );
                  },
            icon: const Icon(Icons.file_download),
            label: const Text('Export CSV Batch'),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: _selectedBatchId == null
                ? null
                : () async {
                    final rows = await db.reportBatch(_selectedBatchId!);
                    if (rows.isEmpty) {
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Data kosong.')),
                      );
                      return;
                    }
                    final biayaOperasional =
                        _parseBiaya(_biayaOperasionalController.text);
                    final pdfBytes = await pdfBatch(
                      _selectedBatchId!,
                      rows,
                      biayaOperasional: biayaOperasional,
                    );
                    final supplierName = _batchSupplierName(rows);
                    final filename =
                        'batch_${_selectedBatchId!}_${_sanitizeFileName(supplierName)}.pdf';
                    final path = await savePdfToDownload(
                      filename,
                      pdfBytes,
                    );
                    if (!context.mounted) return;
                    await _showOpenFileDialog(
                      context,
                      title: 'PDF berhasil dibuat',
                      path: path,
                    );
                  },
            icon: const Icon(Icons.picture_as_pdf),
            label: const Text('Export PDF Batch'),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: _selectedBatchId == null
                ? null
                : () async {
                    final rows = await db.reportBatch(_selectedBatchId!);
                    if (rows.isEmpty) {
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Data kosong.')),
                      );
                      return;
                    }
                    final biayaOperasional =
                        _parseBiaya(_biayaOperasionalController.text);
                    final pdfBytes = await pdfBatchNoProfit(
                      _selectedBatchId!,
                      rows,
                      biayaOperasional: biayaOperasional,
                    );
                    final supplierName = _batchSupplierName(rows);
                    final filename =
                        'batch_${_selectedBatchId!}_${_sanitizeFileName(supplierName)}_nopro.pdf';
                    final path = await savePdfToDownload(
                      filename,
                      pdfBytes,
                    );
                    if (!context.mounted) return;
                    await _showOpenFileDialog(
                      context,
                      title: 'PDF berhasil dibuat',
                      path: path,
                    );
                  },
            icon: const Icon(Icons.picture_as_pdf),
            label: const Text('Export PDF Batch (No Profit)'),
          ),
          const Divider(height: 32),
          Text('Per Supplier',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          DropdownButtonFormField<int?>(
            initialValue: _selectedSupplierId,
            items: supplierProvider.items
                .map(
                  (s) => DropdownMenuItem<int?>(
                    value: s.id,
                    child: Text(s.nama),
                  ),
                )
                .toList(),
            onChanged: (value) => setState(() => _selectedSupplierId = value),
            decoration: const InputDecoration(
              labelText: 'Pilih Supplier',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          _DateRangePicker(
            from: _from,
            to: _to,
            onChanged: (from, to) => setState(() {
              _from = from;
              _to = to;
            }),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: _selectedSupplierId == null
                ? null
                : () async {
                    final rows = await db.reportSupplier(
                      _selectedSupplierId!,
                      _from,
                      _to,
                    );
                    final csv = csvSupplier(rows);
                    final supplierName = _supplierNameById(
                      supplierProvider,
                      _selectedSupplierId!,
                    );
                    final filename =
                        '${_sanitizeFileName(supplierName)}_${_fmtDateFileRange(_from, _to)}.csv';
                    final path = await saveCsvToDownload(
                      filename,
                      csv,
                    );
                    if (!context.mounted) return;
                    _showOpenFolderSnackBar(
                      context,
                      message: 'CSV tersimpan di Download: $path',
                      path: path,
                    );
                  },
            icon: const Icon(Icons.file_download),
            label: const Text('Export CSV Supplier'),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: _selectedSupplierId == null
                ? null
                : () async {
                    final rows = await db.reportSupplier(
                      _selectedSupplierId!,
                      _from,
                      _to,
                    );
                    if (rows.isEmpty) {
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Data kosong.')),
                      );
                      return;
                    }
                    final supplierName = _supplierNameById(
                      supplierProvider,
                      _selectedSupplierId!,
                    );
                    final biayaOperasional =
                        _parseBiaya(_biayaOperasionalController.text);
                    final pdfBytes = await pdfSupplier(
                      _selectedSupplierId!,
                      _from,
                      _to,
                      rows,
                      biayaOperasionalPerHari: biayaOperasional,
                      supplierName: supplierName,
                    );
                    final filename =
                        '${_sanitizeFileName(supplierName)}_${_fmtDateFileRange(_from, _to)}.pdf';
                    final path = await savePdfToDownload(
                      filename,
                      pdfBytes,
                    );
                    if (!context.mounted) return;
                    await _showOpenFileDialog(
                      context,
                      title: 'PDF berhasil dibuat',
                      path: path,
                    );
                  },
            icon: const Icon(Icons.picture_as_pdf),
            label: const Text('Export PDF Supplier'),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: _selectedSupplierId == null
                ? null
                : () async {
                    final rows = await db.reportSupplier(
                      _selectedSupplierId!,
                      _from,
                      _to,
                    );
                    if (rows.isEmpty) {
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Data kosong.')),
                      );
                      return;
                    }
                    final supplierName = _supplierNameById(
                      supplierProvider,
                      _selectedSupplierId!,
                    );
                    final biayaOperasional =
                        _parseBiaya(_biayaOperasionalController.text);
                    final pdfBytes = await pdfSupplierNoProfit(
                      _selectedSupplierId!,
                      _from,
                      _to,
                      rows,
                      biayaOperasionalPerHari: biayaOperasional,
                      supplierName: supplierName,
                    );
                    final filename =
                        '${_sanitizeFileName(supplierName)}_${_fmtDateFileRange(_from, _to)}_nopro.pdf';
                    final path = await savePdfToDownload(
                      filename,
                      pdfBytes,
                    );
                    if (!context.mounted) return;
                    await _showOpenFileDialog(
                      context,
                      title: 'PDF berhasil dibuat',
                      path: path,
                    );
                  },
            icon: const Icon(Icons.picture_as_pdf),
            label: const Text('Export PDF Supplier (No Profit)'),
          ),
          const Divider(height: 32),
          Text('Per Range Tanggal',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          _DateRangePicker(
            from: _from,
            to: _to,
            onChanged: (from, to) => setState(() {
              _from = from;
              _to = to;
            }),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: () async {
              final rows = await db.reportRange(_from, _to);
              if (rows.isEmpty) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Data kosong.')),
                );
                return;
              }
              final dateLabel = _fmtDateFileRange(_from, _to);
              final grouped = _groupRowsBySupplier(rows);
              final savedPaths = <String>[];
              for (final entry in grouped.entries) {
                final supplierName = _sanitizeFileName(entry.key);
                final filename = '${supplierName}_$dateLabel.csv';
                final csv = csvRange(entry.value);
                final path = await saveCsvToDownload(filename, csv);
                savedPaths.add(path);
              }
              if (!context.mounted) return;
              _showOpenFolderSnackBar(
                context,
                message:
                    'CSV tersimpan di Download: ${savedPaths.length} file',
                path: savedPaths.first,
              );
            },
            icon: const Icon(Icons.file_download),
            label: const Text('Export CSV Range'),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: () async {
              final rows = await db.reportRange(_from, _to);
              if (rows.isEmpty) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Data kosong.')),
                );
                return;
              }
              final biayaOperasional =
                  _parseBiaya(_biayaOperasionalController.text);
              final dateLabel = _fmtDateFileRange(_from, _to);
              final grouped = _groupRowsBySupplier(rows);
              final savedPaths = <String>[];
              for (final entry in grouped.entries) {
                final supplierName = entry.key;
                final pdfBytes = await pdfRange(
                  _from,
                  _to,
                  entry.value,
                  biayaOperasionalPerHari: biayaOperasional,
                  supplierName: supplierName,
                );
                final filename =
                    '${_sanitizeFileName(supplierName)}_$dateLabel.pdf';
                final path = await savePdfToDownload(filename, pdfBytes);
                savedPaths.add(path);
              }
              if (!context.mounted) return;
              await _showOpenFileDialog(
                context,
                title: 'PDF berhasil dibuat (${savedPaths.length} file)',
                path: savedPaths.first,
              );
            },
            icon: const Icon(Icons.picture_as_pdf),
            label: const Text('Export PDF Range'),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: () async {
              final rows = await db.reportRange(_from, _to);
              if (rows.isEmpty) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Data kosong.')),
                );
                return;
              }
              final biayaOperasional =
                  _parseBiaya(_biayaOperasionalController.text);
              final dateLabel = _fmtDateFileRange(_from, _to);
              final grouped = _groupRowsBySupplier(rows);
              final savedPaths = <String>[];
              for (final entry in grouped.entries) {
                final supplierName = entry.key;
                final pdfBytes = await pdfRangeNoProfit(
                  _from,
                  _to,
                  entry.value,
                  biayaOperasionalPerHari: biayaOperasional,
                  supplierName: supplierName,
                );
                final filename =
                    '${_sanitizeFileName(supplierName)}_${dateLabel}_nopro.pdf';
                final path = await savePdfToDownload(filename, pdfBytes);
                savedPaths.add(path);
              }
              if (!context.mounted) return;
              await _showOpenFileDialog(
                context,
                title: 'PDF berhasil dibuat (${savedPaths.length} file)',
                path: savedPaths.first,
              );
            },
            icon: const Icon(Icons.picture_as_pdf),
            label: const Text('Export PDF Range (No Profit)'),
          ),
        ],
      ),
    );
  }
}

class _DateRangePicker extends StatelessWidget {
  const _DateRangePicker({
    required this.from,
    required this.to,
    required this.onChanged,
  });

  final DateTime from;
  final DateTime to;
  final void Function(DateTime from, DateTime to) onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: from,
                firstDate: DateTime(2020),
                lastDate: DateTime(2100),
              );
              if (picked == null) return;
              onChanged(picked, to);
            },
            child: Text('Dari: ${_fmtDate(from)}'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: OutlinedButton(
            onPressed: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: to,
                firstDate: DateTime(2020),
                lastDate: DateTime(2100),
              );
              if (picked == null) return;
              onChanged(from, picked);
            },
            child: Text('Sampai: ${_fmtDate(to)}'),
          ),
        ),
      ],
    );
  }
}

String _fmtDate(DateTime date) {
  return '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/'
      '${date.year}';
}

String _fmtDateFile(DateTime date) {
  return '${date.day.toString().padLeft(2, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.year}';
}

String _fmtDateFileRange(DateTime from, DateTime to) {
  return '${_fmtDateFile(from)}-${_fmtDateFile(to)}';
}

String _batchSupplierName(List<Map<String, Object?>> rows) {
  if (rows.isEmpty) return 'supplier';
  return (rows.first['supplier_nama'] as String?) ?? 'supplier';
}

String _supplierNameById(SupplierProvider provider, int id) {
  for (final item in provider.items) {
    if (item.id == id) return item.nama;
  }
  return 'supplier';
}

String _sanitizeFileName(String value) {
  final trimmed = value.trim();
  if (trimmed.isEmpty) return 'supplier';
  final replaced = trimmed.replaceAll(RegExp(r'\\s+'), '_');
  final cleaned = replaced.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '');
  return cleaned.isEmpty ? 'supplier' : cleaned;
}

Map<String, List<Map<String, Object?>>> _groupRowsBySupplier(
  List<Map<String, Object?>> rows,
) {
  final grouped = <String, List<Map<String, Object?>>>{};
  for (final row in rows) {
    final name = (row['supplier_nama'] as String?) ?? 'supplier';
    grouped.putIfAbsent(name, () => []).add(row);
  }
  return grouped;
}

int _parseBiaya(String value) {
  return parseRupiah(value);
}

Future<void> _showOpenFileDialog(
  BuildContext context, {
  required String title,
  required String path,
}) async {
  final isDownload = path.contains('/Download/');
  await showDialog<void>(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: Text(title),
        content: Text('File tersimpan di Download:\n$path'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Tutup'),
          ),
          FilledButton(
            onPressed: () async {
              try {
                await _openFolderWithFeedback(context, path);
              } finally {
                if (context.mounted) {
                  Navigator.of(context).pop();
                }
              }
            },
            child: Text(isDownload ? 'Buka Download' : 'Buka Folder'),
          ),
        ],
      );
    },
  );
}

void _showOpenFolderSnackBar(
  BuildContext context, {
  required String message,
  required String path,
}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      action: SnackBarAction(
        label: 'Buka',
        onPressed: () async {
          await _openFolderWithFeedback(context, path);
        },
      ),
    ),
  );
}

Future<void> _openFolderWithFeedback(
  BuildContext context,
  String path,
) async {
  try {
    await _openFolderForPath(path);
  } on MissingPluginException {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Fitur buka folder belum tersedia di platform ini.',
          ),
        ),
      );
    }
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal membuka folder.'),
        ),
      );
    }
  }
}

Future<void> _openFolderForPath(String path) async {
  if (Platform.isAndroid) {
    // Try to open Downloads via DocumentsUI when file is saved there.
    if (path.contains('/Download/')) {
      const uri =
          'content://com.android.externalstorage.documents/document/primary:Download';
      final intent = AndroidIntent(
        action: 'android.intent.action.VIEW',
        data: uri,
        flags: <int>[0x10000000], // FLAG_ACTIVITY_NEW_TASK
      );
      await intent.launch();
      return;
    }
  }
  // Fallback: try opening the file location directly.
  final dirPath = File(path).parent.path;
  await OpenFilex.open(dirPath);
}

class _BiayaOperasionalField extends StatelessWidget {
  const _BiayaOperasionalField({required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: false),
          decoration: const InputDecoration(
            labelText: 'Biaya operasional (per hari)',
            prefixText: 'Rp ',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 6),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: controller,
          builder: (context, value, _) {
            final biaya = parseRupiah(value.text);
            return Text(
              'Terbaca: ${formatRupiah(biaya)}',
              style: Theme.of(context).textTheme.bodySmall,
            );
          },
        ),
      ],
    );
  }
}
