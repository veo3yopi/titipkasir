import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/barang_provider.dart';
import '../../providers/kategori_provider.dart';
import '../../data/models.dart';
import '../../utils/currency.dart';
import '../widgets/rupiah_input_formatter.dart';

class BarangFormPage extends StatefulWidget {
  const BarangFormPage({super.key, this.barang});

  final Barang? barang;

  @override
  State<BarangFormPage> createState() => _BarangFormPageState();
}

class _BarangFormPageState extends State<BarangFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _namaController = TextEditingController();
  final _hargaSupplierController = TextEditingController();
  final _hargaJualController = TextEditingController();
  int? _selectedKategoriId;
  String? _selectedSatuan;

  static const _satuanOptions = [
    'Botol',
    'Liter',
    'Box',
    'Pack',
    'PCS',
  ];

  @override
  void initState() {
    super.initState();
    final barang = widget.barang;
    if (barang != null) {
      _namaController.text = barang.nama;
      _hargaSupplierController.text =
          barang.hargaSupplierDefault > 0
              ? formatRupiah(barang.hargaSupplierDefault)
              : '';
      _hargaJualController.text =
          barang.hargaJualDefault > 0
              ? formatRupiah(barang.hargaJualDefault)
              : '';
      _selectedSatuan = barang.satuan;
      _selectedKategoriId = barang.kategoriId;
    }
  }

  @override
  void dispose() {
    _namaController.dispose();
    _hargaSupplierController.dispose();
    _hargaJualController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.barang != null;
    final barangProvider = context.watch<BarangProvider>();
    final kategoriProvider = context.watch<KategoriProvider>();
    final kategoriItems = kategoriProvider.items;
    final kategoriKosong = kategoriItems.isEmpty;
    final selectedKategoriId = _selectedKategoriId ??
        (kategoriItems.isNotEmpty ? kategoriItems.first.id : null);

    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? 'Edit Barang' : 'Tambah Barang')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _namaController,
              decoration: const InputDecoration(
                labelText: 'Nama',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Nama wajib diisi';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int?>(
              initialValue: selectedKategoriId,
              items: kategoriItems
                  .map(
                    (item) => DropdownMenuItem<int?>(
                      value: item.id,
                      child: Text(item.nama),
                    ),
                  )
                  .toList(),
              onChanged: (value) => setState(() => _selectedKategoriId = value),
              decoration: const InputDecoration(
                labelText: 'Kategori',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null) return 'Kategori wajib diisi';
                return null;
              },
            ),
            if (kategoriKosong)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Buat kategori dulu sebelum menambah barang.',
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _selectedSatuan,
              items: _satuanOptions
                  .map(
                    (item) => DropdownMenuItem<String>(
                      value: item,
                      child: Text(item),
                    ),
                  )
                  .toList(),
              onChanged: (value) => setState(() => _selectedSatuan = value),
              decoration: const InputDecoration(
                labelText: 'Satuan',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Satuan wajib diisi';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _hargaSupplierController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: false),
              inputFormatters: [RupiahInputFormatter()],
              decoration: const InputDecoration(
                labelText: 'Harga Supplier (Default)',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                final parsed = parseRupiah(value ?? '');
                if (parsed <= 0) {
                  return 'Harga supplier wajib diisi';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _hargaJualController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: false),
              inputFormatters: [RupiahInputFormatter()],
              decoration: const InputDecoration(
                labelText: 'Harga Jual (Default)',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                final parsed = parseRupiah(value ?? '');
                if (parsed <= 0) {
                  return 'Harga jual wajib diisi';
                }
                return null;
              },
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: kategoriKosong
                  ? null
                  : () async {
                      if (!_formKey.currentState!.validate()) return;
                      final kategoriId = _selectedKategoriId ?? selectedKategoriId;
                      if (kategoriId == null) return;
                      final kategoriNama = kategoriItems
                          .firstWhere((k) => k.id == kategoriId)
                          .nama;
                      final barang = Barang(
                        id: widget.barang?.id,
                        nama: _namaController.text.trim(),
                        kategoriId: kategoriId,
                        kategoriNama: kategoriNama,
                        satuan: _selectedSatuan?.trim() ?? '',
                        hargaSupplierDefault:
                            parseRupiah(_hargaSupplierController.text),
                        hargaJualDefault:
                            parseRupiah(_hargaJualController.text),
                      );
                      final error = isEdit
                          ? await barangProvider.update(barang)
                          : await barangProvider.add(barang);
                      if (!context.mounted) return;
                      if (error != null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(error)),
                        );
                        return;
                      }
                      Navigator.of(context).pop();
                    },
              child: Text(isEdit ? 'Simpan Perubahan' : 'Tambah Barang'),
            ),
          ],
        ),
      ),
    );
  }
}
