import 'package:flutter/material.dart';

import '../data/data_contoh.dart';
import '../data/preferensi.dart';
import '../main.dart';
import '../model/pengiriman.dart';
import '../widget/kartu_pengiriman.dart';
import 'detail_pengiriman_page.dart';
import 'form_pengiriman_page.dart';
import 'order_page.dart';
import 'peta_armada_page.dart';
import 'pindai_page.dart';
import 'stok_page.dart';

class DaftarPengirimanPage extends StatefulWidget {
  const DaftarPengirimanPage({super.key});

  @override
  State<DaftarPengirimanPage> createState() => _DaftarPengirimanPageState();
}

class _DaftarPengirimanPageState extends State<DaftarPengirimanPage> {
  late List<Pengiriman> _daftar;
  String _filterStatus = 'Semua';

  @override
  void initState() {
    super.initState();
    _daftar = List<Pengiriman>.from(dataPengiriman);
  }

  List<Pengiriman> get _hasilSaring => _filterStatus == 'Semua'
      ? _daftar
      : _daftar.where((p) => p.status == _filterStatus).toList();

  Future<void> _bukaFormulir() async {
    final hasil = await Navigator.push<Pengiriman>(
      context,
      MaterialPageRoute(
        builder: (_) => FormPengirimanPage(
          resiTerdaftar: _daftar.map((p) => p.resi).toList(),
        ),
      ),
    );

    if (hasil != null) {
      setState(() => _daftar.insert(0, hasil));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Pengiriman ${hasil.resi} berhasil ditambahkan'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    const opsi = ['Semua', 'Menunggu Pickup', 'Dalam Perjalanan', 'Diterima'];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Daftar Pengiriman'),
        actions: [
          // Modul 10 (B): Tombol menuju PindaiPage
          IconButton(
            icon: const Icon(Icons.qr_code_scanner),
            tooltip: 'Pindai Kode Barang',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const PindaiPage()),
              );
            },
          ),
          // Modul 10 (D): Tombol menuju PetaArmadaPage
          IconButton(
            icon: const Icon(Icons.map_outlined),
            tooltip: 'Peta Armada',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => PetaArmadaPage(daftarPengiriman: _daftar),
                ),
              );
            },
          ),
          // Modul 9 (E.1): Tombol menuju OrderPage
          IconButton(
            icon: const Icon(Icons.cloud_outlined),
            tooltip: 'Order Layanan Web',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const OrderPage()),
              );
            },
          ),
          // Pengujian F.1: Tombol menuju StokPage
          IconButton(
            icon: const Icon(Icons.inventory_2),
            tooltip: 'Kelola Stok Gudang',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const StokPage()),
              );
            },
          ),
          // Tugas Praktikum G.3: Tombol preferensi mode gelap
          ValueListenableBuilder<ThemeMode>(
            valueListenable: themeNotifier,
            builder: (context, currentMode, _) {
              final isDark = currentMode == ThemeMode.dark;
              return IconButton(
                icon: Icon(isDark ? Icons.light_mode : Icons.dark_mode),
                tooltip: isDark ? 'Mode Terang' : 'Mode Gelap',
                onPressed: () async {
                  final nextMode = isDark ? ThemeMode.light : ThemeMode.dark;
                  await Preferensi().setModeGelap(nextMode == ThemeMode.dark);
                  themeNotifier.value = nextMode;
                },
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: opsi.map((o) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(o),
                    selected: _filterStatus == o,
                    onSelected: (_) => setState(() => _filterStatus = o),
                  ),
                );
              }).toList(),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Text(
              'Menampilkan ${_hasilSaring.length} dari ${_daftar.length} data',
              style: const TextStyle(color: Colors.grey),
            ),
          ),
          Expanded(
            child: _hasilSaring.isEmpty
                ? const Center(child: Text('Tidak ada data pengiriman'))
                : ListView.builder(
                    itemCount: _hasilSaring.length,
                    itemBuilder: (context, i) {
                      final item = _hasilSaring[i];
                      return KartuPengiriman(
                        pengiriman: item,
                        onTap: () async {
                          final hapus = await Navigator.push<bool>(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  DetailPengirimanPage(pengiriman: item),
                            ),
                          );
                          if (hapus == true) {
                            setState(
                              () => _daftar.removeWhere(
                                (p) => p.resi == item.resi,
                              ),
                            );
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Pengiriman ${item.resi} berhasil dihapus',
                                ),
                              ),
                            );
                          } else {
                            setState(() {});
                          }
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _bukaFormulir,
        icon: const Icon(Icons.add),
        label: const Text('Pengiriman Baru'),
      ),
    );
  }
}
