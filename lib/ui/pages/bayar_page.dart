import 'package:flutter/material.dart';

import '../../utils/currency.dart';

class BayarPage extends StatefulWidget {
  const BayarPage({super.key, required this.total});

  final int total;

  @override
  State<BayarPage> createState() => _BayarPageState();
}

class _BayarPageState extends State<BayarPage> {
  final _bayarController = TextEditingController();

  @override
  void dispose() {
    _bayarController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.total;
    return Scaffold(
      appBar: AppBar(title: const Text('Pembayaran')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Total'),
                Text(
                  formatRupiah(total),
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _bayarController,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: false),
            decoration: const InputDecoration(
              labelText: 'Nominal bayar',
              prefixText: 'Rp ',
            ),
          ),
          const SizedBox(height: 10),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: _bayarController,
            builder: (context, value, _) {
              final bayar = parseRupiah(value.text);
              final kembalian = bayar - total;
              final label = kembalian >= 0 ? 'Kembalian' : 'Kurang';
              final valueText = formatRupiah(kembalian.abs());
              final color = kembalian >= 0
                  ? Colors.green.shade700
                  : Colors.red.shade700;
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(label),
                  Text(
                    valueText,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: color,
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () {
                final bayar = parseRupiah(_bayarController.text);
                if (bayar <= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text('Nominal bayar wajib diisi.'),
                      backgroundColor: Colors.red.shade700,
                    ),
                  );
                  return;
                }
                Navigator.of(context).pop(bayar);
              },
              child: const Text('Simpan'),
            ),
          ),
        ],
      ),
    );
  }
}
