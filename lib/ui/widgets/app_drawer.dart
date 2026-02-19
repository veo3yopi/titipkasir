import 'package:flutter/material.dart';
class AppDrawer extends StatelessWidget {
  const AppDrawer({
    super.key,
    required this.currentIndex,
    required this.onSelect,
  });

  final int currentIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color:
                    Theme.of(context).colorScheme.primary.withValues(alpha: 0.16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipOval(
                    child: Image.asset(
                      'lib/images/titipkasir.png',
                      width: 36,
                      height: 36,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'TitipKasir',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  Text(
                    'Titip Konsinyasi',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  ListTile(
                    selected: currentIndex == 0,
                    leading: const Icon(Icons.dashboard_outlined),
                    title: const Text('Dashboard'),
                    onTap: () => onSelect(0),
                  ),
                  ListTile(
                    selected: currentIndex == 2,
                    leading: const Icon(Icons.category_outlined),
                    title: const Text('Manajemen Kategori'),
                    onTap: () => onSelect(2),
                  ),
                  ListTile(
                    selected: currentIndex == 1,
                    leading: const Icon(Icons.inventory_2_outlined),
                    title: const Text('Manajemen Produk'),
                    onTap: () => onSelect(1),
                  ),

                  ListTile(
                    selected: currentIndex == 3,
                    leading: const Icon(Icons.people_outline),
                    title: const Text('Supplier'),
                    onTap: () => onSelect(3),
                  ),
                  ListTile(
                    selected: currentIndex == 4,
                    leading: const Icon(Icons.inventory),
                    title: const Text('Barang Masuk'),
                    onTap: () => onSelect(4),
                  ),
                  ListTile(
                    selected: currentIndex == 5,
                    leading: const Icon(Icons.point_of_sale),
                    title: const Text('Penjualan'),
                    onTap: () => onSelect(5),
                  ),
                  // Retur menu intentionally hidden (flow: closed batch ends sales/returns)
                  ListTile(
                    selected: currentIndex == 7,
                    leading: const Icon(Icons.description_outlined),
                    title: const Text('Laporan'),
                    onTap: () => onSelect(7),
                  ),
                  ListTile(
                    selected: currentIndex == 8,
                    leading: const Icon(Icons.stacked_line_chart),
                    title: const Text('Ringkasan Stok'),
                    onTap: () => onSelect(8),
                  ),
                  ListTile(
                    selected: currentIndex == 9,
                    leading: const Icon(Icons.receipt_long),
                    title: const Text('Riwayat Penjualan'),
                    onTap: () => onSelect(9),
                  ),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('Versi 3.0'),
            ),
          ],
        ),
      ),
    );
  }
}
