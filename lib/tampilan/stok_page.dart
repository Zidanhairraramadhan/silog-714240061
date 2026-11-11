import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/preferensi.dart';
import '../data/stok_repository.dart';
import '../model/stok.dart';

class StokPage extends StatefulWidget {
  const StokPage({super.key});

  @override
  State<StokPage> createState() => _StokPageState();
}

class _StokPageState extends State<StokPage> {
  final _repo = StokRepository.instance;
  final _pref = Preferensi();

  List<Stok> _daftar = [];
  String _gudang = 'GD-BDG';
  bool _memuat = true;

  // Tugas Praktikum G.2: Pencarian nama barang
  final _cariC = TextEditingController();
  bool _modeCari = false;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  @override
  void dispose() {
    _cariC.dispose();
    super.dispose();
  }

  Future<void> _muat() async {
    setState(() => _memuat = true);
    _gudang = await _pref.ambilGudangTerakhir();
    final data =
        _cariC.text.trim().isEmpty
            ? await _repo.ambilSemua(kodeGudang: _gudang)
            : await _repo.cari(kueri: _cariC.text.trim(), kodeGudang: _gudang);
    if (!mounted) return;
    setState(() {
      _daftar = data;
      _memuat = false;
    });
  }

  Future<void> _gantiGudang(String kodeBaru) async {
    await _pref.simpanGudangTerakhir(kodeBaru);
    await _muat();
  }

  // Pengujian F.2: Penambahan data contoh
  Future<void> _tambahContoh() async {
    final nomor = _daftar.length + 1;
    await _repo.simpan(
      Stok(
        kodeBarang: 'B-${DateTime.now().millisecondsSinceEpoch % 10000}',
        namaBarang: 'Barang Uji $nomor',
        kodeGudang: _gudang,
        jumlah: 25,
        diperbaruiPada: DateTime.now(),
      ),
    );
    await _muat();
  }

  // Tugas Praktikum G.1: Formulir penambahan stok dengan validasi
  Future<void> _bukaFormTambahStok() async {
    final formKey = GlobalKey<FormState>();
    final kodeC = TextEditingController(
      text: 'B-${DateTime.now().millisecondsSinceEpoch % 10000}',
    );
    final namaC = TextEditingController();
    final jumlahC = TextEditingController(text: '10');

    final hasil = await showDialog<bool>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: const Text('Tambah Stok Barang'),
            content: SingleChildScrollView(
              child: Form(
                key: formKey,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: kodeC,
                      decoration: const InputDecoration(
                        labelText: 'Kode Barang',
                        border: OutlineInputBorder(),
                      ),
                      textCapitalization: TextCapitalization.characters,
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'Kode barang wajib diisi';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: namaC,
                      decoration: const InputDecoration(
                        labelText: 'Nama Barang',
                        hintText: 'Contoh: Sepatu Lari',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'Nama barang wajib diisi';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: jumlahC,
                      decoration: const InputDecoration(
                        labelText: 'Jumlah Unit',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'Jumlah wajib diisi';
                        }
                        final angka = int.tryParse(v.trim());
                        if (angka == null || angka < 1) {
                          return 'Jumlah minimal 1 unit';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Batal'),
              ),
              FilledButton(
                onPressed: () async {
                  if (formKey.currentState!.validate()) {
                    await _repo.simpan(
                      Stok(
                        kodeBarang: kodeC.text.trim().toUpperCase(),
                        namaBarang: namaC.text.trim(),
                        kodeGudang: _gudang,
                        jumlah: int.parse(jumlahC.text.trim()),
                        diperbaruiPada: DateTime.now(),
                      ),
                    );
                    if (ctx.mounted) Navigator.pop(ctx, true);
                  }
                },
                child: const Text('Simpan'),
              ),
            ],
          ),
    );

    kodeC.dispose();
    namaC.dispose();
    jumlahC.dispose();

    if (hasil == true) {
      await _muat();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Data stok baru berhasil disimpan')),
      );
    }
  }

  Future<void> _ubahJumlah(Stok stok, int delta) async {
    final baru = stok.jumlah + delta;
    if (baru < 0) return;
    await _repo.perbarui(stok.salinDengan(jumlah: baru));
    await _muat();
  }

  Future<void> _hapus(Stok stok) async {
    final ya = await showDialog<bool>(
      context: context,
      builder:
          (_) => AlertDialog(
            title: const Text('Hapus data stok'),
            content: Text('Hapus ${stok.namaBarang} dari gudang $_gudang?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Batal'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Hapus'),
              ),
            ],
          ),
    );
    if (ya == true && stok.id != null) {
      await _repo.hapus(stok.id!);
      await _muat();
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = _daftar.fold<int>(0, (a, s) => a + s.jumlah);
    const daftarGudang = ['GD-BDG', 'GD-SBY', 'GD-JKT', 'GD-MKS'];

    return Scaffold(
      appBar: AppBar(
        title:
            _modeCari
                ? TextField(
                  controller: _cariC,
                  autofocus: true,
                  decoration: const InputDecoration(
                    hintText: 'Cari nama barang...',
                    border: InputBorder.none,
                  ),
                  onChanged: (_) => _muat(),
                )
                : Text('Stok Gudang $_gudang'),
        actions: [
          IconButton(
            icon: Icon(_modeCari ? Icons.close : Icons.search),
            tooltip: _modeCari ? 'Tutup Pencarian' : 'Cari Barang',
            onPressed: () {
              setState(() {
                _modeCari = !_modeCari;
                if (!_modeCari) {
                  _cariC.clear();
                  _muat();
                }
              });
            },
          ),
          PopupMenuButton<String>(
            tooltip: 'Pilih Gudang',
            icon: const Icon(Icons.warehouse),
            onSelected: _gantiGudang,
            itemBuilder:
                (context) =>
                    daftarGudang
                        .map(
                          (g) => PopupMenuItem(
                            value: g,
                            child: Row(
                              children: [
                                Icon(
                                  g == _gudang
                                      ? Icons.check_circle
                                      : Icons.circle_outlined,
                                  size: 18,
                                  color:
                                      g == _gudang
                                          ? Theme.of(
                                            context,
                                          ).colorScheme.primary
                                          : Colors.grey,
                                ),
                                const SizedBox(width: 8),
                                Text(g),
                              ],
                            ),
                          ),
                        )
                        .toList(),
          ),
          IconButton(
            icon: const Icon(Icons.playlist_add),
            tooltip: 'Tambah Data Contoh',
            onPressed: _tambahContoh,
          ),
        ],
      ),
      body:
          _memuat
              ? const Center(child: CircularProgressIndicator())
              : Column(
                children: [
                  Container(
                    width: double.infinity,
                    color: Theme.of(
                      context,
                    ).colorScheme.surfaceContainerHighest.withValues(
                      alpha: 0.5,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    child: Text(
                      'Total stok: $total unit dari ${_daftar.length} jenis barang',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  Expanded(
                    child:
                        _daftar.isEmpty
                            ? Center(
                              child: Text(
                                _cariC.text.isEmpty
                                    ? 'Belum ada data stok di gudang $_gudang'
                                    : 'Tidak ada barang cocok dengan "${_cariC.text}"',
                                style: const TextStyle(color: Colors.grey),
                              ),
                            )
                            : ListView.builder(
                              itemCount: _daftar.length,
                              itemBuilder: (context, i) {
                                final s = _daftar[i];
                                return Card(
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 4,
                                  ),
                                  child: ListTile(
                                    leading: CircleAvatar(
                                      child: Text(
                                        s.namaBarang.isNotEmpty
                                            ? s.namaBarang[0].toUpperCase()
                                            : 'B',
                                      ),
                                    ),
                                    title: Text(
                                      s.namaBarang,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    subtitle: Text(
                                      '${s.kodeBarang} • ${s.jumlah} unit',
                                    ),
                                    trailing: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          icon: const Icon(
                                            Icons.remove_circle_outline,
                                            color: Colors.orange,
                                          ),
                                          tooltip: 'Kurang 1 unit',
                                          onPressed: () => _ubahJumlah(s, -1),
                                        ),
                                        IconButton(
                                          icon: const Icon(
                                            Icons.add_circle_outline,
                                            color: Colors.green,
                                          ),
                                          tooltip: 'Tambah 1 unit',
                                          onPressed: () => _ubahJumlah(s, 1),
                                        ),
                                        IconButton(
                                          icon: const Icon(
                                            Icons.delete_outline,
                                            color: Colors.red,
                                          ),
                                          tooltip: 'Hapus data',
                                          onPressed: () => _hapus(s),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                  ),
                ],
              ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _bukaFormTambahStok,
        icon: const Icon(Icons.add),
        label: const Text('Tambah Stok'),
      ),
    );
  }
}
