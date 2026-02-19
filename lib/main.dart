import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:media_store_plus/media_store_plus.dart';

import 'data/app_db.dart';
import 'providers/barang_provider.dart';
import 'providers/kategori_provider.dart';
import 'providers/supplier_provider.dart';
import 'providers/batch_provider.dart';
import 'providers/transaction_provider.dart';
import 'ui/pages/barang_page.dart';
import 'ui/pages/kategori_page.dart';
import 'ui/pages/supplier_page.dart';
import 'ui/pages/batch_page.dart';
import 'ui/pages/home_page.dart';
import 'ui/pages/penjualan_page.dart';
import 'ui/pages/retur_page.dart';
import 'ui/pages/report_page.dart';
import 'ui/pages/stock_summary_page.dart';
import 'ui/pages/penjualan_history_page.dart';
import 'ui/widgets/app_drawer.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (Platform.isAndroid) {
    MediaStore.appFolder = 'TitipKasir';
    await MediaStore.ensureInitialized();
  }
  await initializeDateFormatting('id_ID', null);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider(create: (_) => AppDb.instance),
        ChangeNotifierProvider(
          create: (context) => KategoriProvider(context.read<AppDb>())..load(),
        ),
        ChangeNotifierProvider(
          create: (context) => BarangProvider(context.read<AppDb>())..load(),
        ),
        ChangeNotifierProvider(
          create: (context) => SupplierProvider(context.read<AppDb>())..load(),
        ),
        ChangeNotifierProvider(
          create: (context) => BatchProvider(context.read<AppDb>())..load(),
        ),
        ChangeNotifierProvider(
          create: (context) => TransactionProvider(context.read<AppDb>()),
        ),
      ],
      child: MaterialApp(
        title: 'TitipKasir',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF4C1D95),
            primary: const Color(0xFF4C1D95),
            secondary: const Color(0xFFF4E8D1),
            surface: const Color(0xFFF8F7F4),
            error: const Color(0xFFE76F51),
          ),
          scaffoldBackgroundColor: const Color(0xFFF8F7F4),
          useMaterial3: true,
          textTheme: GoogleFonts.manropeTextTheme(),
          appBarTheme: const AppBarTheme(centerTitle: false, elevation: 0),
          bottomNavigationBarTheme: BottomNavigationBarThemeData(
            backgroundColor: const Color(0xFFF8F7F4),
            selectedItemColor: const Color(0xFF4C1D95),
            unselectedItemColor: const Color(0xFF6B7280),
            type: BottomNavigationBarType.fixed,
            showUnselectedLabels: true,
          ),
          cardTheme: CardThemeData(
            color: const Color(0xFFFFFFFF),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: const Color(0xFFF2EEE8),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
          filledButtonTheme: FilledButtonThemeData(
            style: FilledButton.styleFrom(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          outlinedButtonTheme: OutlinedButtonThemeData(
            style: OutlinedButton.styleFrom(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
        home: const HomeShell(),
      ),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    const bottomNavTargets = [0, 5, 4, 9, 8];
    final bottomIndex = bottomNavTargets.indexOf(_index);
    final drawer = AppDrawer(
      currentIndex: _index,
      onSelect: (value) {
        setState(() => _index = value);
        Navigator.of(context).pop();
      },
    );
    final pages = [
      HomePage(drawer: drawer),
      BarangPage(drawer: drawer),
      KategoriPage(drawer: drawer),
      SupplierPage(drawer: drawer),
      BatchPage(drawer: drawer),
      PenjualanPage(drawer: drawer),
      ReturPage(drawer: drawer),
      ReportPage(drawer: drawer),
      StockSummaryPage(drawer: drawer),
      PenjualanHistoryPage(drawer: drawer),
    ];

    return Scaffold(
      body: pages[_index],
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: bottomIndex >= 0 ? bottomIndex : 0,
        onTap: (value) => setState(() => _index = bottomNavTargets[value]),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_outlined),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.point_of_sale),
            label: 'Penjualan',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.inventory),
            label: 'Barang Masuk',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.receipt_long_outlined),
            label: 'Riwayat',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.stacked_line_chart),
            label: 'Stok',
          ),
        ],
      ),
    );
  }
}
