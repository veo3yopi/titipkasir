class Supplier {
  const Supplier({this.id, required this.nama, required this.kontak, required this.alamat});

  final int? id;
  final String nama;
  final String kontak;
  final String alamat;

  Supplier copyWith({int? id, String? nama, String? kontak, String? alamat}) {
    return Supplier(
      id: id ?? this.id,
      nama: nama ?? this.nama,
      kontak: kontak ?? this.kontak,
      alamat: alamat ?? this.alamat,
    );
  }
}

class Kategori {
  const Kategori({this.id, required this.nama});

  final int? id;
  final String nama;

  Kategori copyWith({int? id, String? nama}) {
    return Kategori(
      id: id ?? this.id,
      nama: nama ?? this.nama,
    );
  }
}

class Barang {
  const Barang({
    this.id,
    required this.nama,
    required this.kategoriId,
    required this.kategoriNama,
    required this.satuan,
    required this.hargaSupplierDefault,
    required this.hargaJualDefault,
  });

  final int? id;
  final String nama;
  final int kategoriId;
  final String kategoriNama;
  final String satuan;
  final int hargaSupplierDefault;
  final int hargaJualDefault;

  Barang copyWith({
    int? id,
    String? nama,
    int? kategoriId,
    String? kategoriNama,
    String? satuan,
    int? hargaSupplierDefault,
    int? hargaJualDefault,
  }) {
    return Barang(
      id: id ?? this.id,
      nama: nama ?? this.nama,
      kategoriId: kategoriId ?? this.kategoriId,
      kategoriNama: kategoriNama ?? this.kategoriNama,
      satuan: satuan ?? this.satuan,
      hargaSupplierDefault:
          hargaSupplierDefault ?? this.hargaSupplierDefault,
      hargaJualDefault: hargaJualDefault ?? this.hargaJualDefault,
    );
  }
}

class Batch {
  const Batch({
    this.id,
    required this.supplierId,
    required this.supplierNama,
    required this.batchNo,
    required this.tanggal,
    required this.catatan,
    required this.status,
  });

  final int? id;
  final int supplierId;
  final String supplierNama;
  final int batchNo;
  final DateTime tanggal;
  final String catatan;
  final String status; // open/closed
}

class BatchItem {
  const BatchItem({
    this.id,
    required this.batchId,
    required this.barangId,
    required this.barangNama,
    required this.satuan,
    required this.hargaSupplier,
    required this.hargaJual,
    required this.qtyMasuk,
    required this.qtyTerjual,
    required this.qtyRetur,
  });

  final int? id;
  final int batchId;
  final int barangId;
  final String barangNama;
  final String satuan;
  final int hargaSupplier;
  final int hargaJual;
  final int qtyMasuk;
  final int qtyTerjual;
  final int qtyRetur;

  int get sisa => qtyMasuk - qtyTerjual - qtyRetur;
  int get komisiPerItem => hargaJual - hargaSupplier;
}

class Penjualan {
  const Penjualan({
    this.id,
    required this.tanggal,
    required this.catatan,
  });

  final int? id;
  final DateTime tanggal;
  final String catatan;
}

class PenjualanItem {
  const PenjualanItem({
    this.id,
    required this.penjualanId,
    required this.batchItemId,
    required this.qty,
    required this.hargaJual,
  });

  final int? id;
  final int penjualanId;
  final int batchItemId;
  final int qty;
  final int hargaJual;
}

class Retur {
  const Retur({
    this.id,
    required this.tanggal,
    required this.catatan,
  });

  final int? id;
  final DateTime tanggal;
  final String catatan;
}

class ReturItem {
  const ReturItem({
    this.id,
    required this.returId,
    required this.batchItemId,
    required this.qty,
  });

  final int? id;
  final int returId;
  final int batchItemId;
  final int qty;
}
