import 'package:flutter/material.dart';

import '../data/order_api.dart';
import '../model/order.dart';

class OrderPage extends StatefulWidget {
  const OrderPage({super.key});

  @override
  State<OrderPage> createState() => _OrderPageState();
}

class _OrderPageState extends State<OrderPage> {
  final _api = OrderApi();
  final _cache = OrderCache.instance;
  final _cariC = TextEditingController();

  late Future<List<Order>> _future;
  String? _pesanPeringatan;
  String _kataKunci = '';

  @override
  void initState() {
    super.initState();
    _future = _ambilDenganCadangan();
  }

  @override
  void dispose() {
    _api.tutup();
    _cariC.dispose();
    super.dispose();
  }

  /// Bagian F: Pengambilan data daring dengan cadangan lokal Sembast
  Future<List<Order>> _ambilDenganCadangan() async {
    try {
      final daring = await _api.ambilDaftar();
      await _cache.simpanSemua(daring);
      _pesanPeringatan = null;
      return daring;
    } on GagalApi catch (e) {
      final lokal = await _cache.ambilSemua();
      if (lokal.isEmpty) rethrow;
      _pesanPeringatan = 'Menampilkan data tersimpan. $e';
      return lokal;
    }
  }

  Future<void> _muatUlang() async {
    setState(() {
      _pesanPeringatan = null;
      _future = _ambilDenganCadangan();
    });
  }

  Future<void> _kosongkanCache() async {
    await _cache.kosongkan();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Cadangan lokal order dikosongkan')),
    );
    await _muatUlang();
  }

  Future<void> _kirimContoh() async {
    try {
      final hasil = await _api.kirimOrder(
        Order(
          idPelanggan: 7,
          judul: 'Order pengiriman Bandung - Surabaya',
          keterangan: '3 koli, berat total 42 kg, layanan reguler',
        ),
      );
      debugPrint('POST /posts berhasil -> status 201, id: ${hasil.id}');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Order terkirim dengan id ${hasil.id}')),
      );
    } on GagalApi catch (e) {
      debugPrint('POST /posts gagal -> $e (kode: ${e.kode})');
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal: $e')));
    }
  }

  /// Tugas Praktikum G.2: Dialog edit untuk menguji metode PUT
  Future<void> _editOrder(List<Order> daftar, int indeks, Order order) async {
    if (order.id == null) return;
    final formKey = GlobalKey<FormState>();
    final judulC = TextEditingController(text: order.judul);
    final ketC = TextEditingController(text: order.keterangan);

    final simpan = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Ubah Order #${order.id}'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: judulC,
                decoration: const InputDecoration(
                  labelText: 'Judul Order',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Judul wajib diisi' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: ketC,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Keterangan',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => v == null || v.trim().isEmpty
                    ? 'Keterangan wajib diisi'
                    : null,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(ctx, true);
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    final judulBaru = judulC.text.trim();
    final ketBaru = ketC.text.trim();
    judulC.dispose();
    ketC.dispose();

    if (simpan != true) return;

    try {
      final hasil = await _api.perbaruiOrder(
        Order(
          id: order.id,
          idPelanggan: order.idPelanggan,
          judul: judulBaru,
          keterangan: ketBaru,
        ),
      );
      debugPrint('PUT /posts/${order.id} berhasil -> status 200');
      if (!mounted) return;
      setState(() => daftar[indeks] = hasil);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Order #${hasil.id} berhasil diperbarui')),
      );
    } on GagalApi catch (e) {
      debugPrint('PUT /posts/${order.id} gagal -> $e (kode: ${e.kode})');
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal memperbarui: $e')));
    }
  }

  /// Tugas Praktikum G.2: Konfirmasi hapus untuk menguji metode DELETE
  Future<void> _hapusOrder(List<Order> daftar, Order order) async {
    if (order.id == null) return;
    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Order'),
        content: Text('Yakin menghapus Order #${order.id}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (yakin != true) return;

    try {
      await _api.hapusOrder(order.id!);
      debugPrint('DELETE /posts/${order.id} berhasil -> status 200');
      if (!mounted) return;
      setState(() => daftar.removeWhere((e) => e.id == order.id));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Order #${order.id} berhasil dihapus')),
      );
    } on GagalApi catch (e) {
      debugPrint('DELETE /posts/${order.id} gagal -> $e (kode: ${e.kode})');
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal menghapus: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Order dari Layanan Web'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Muat Ulang',
            onPressed: _muatUlang,
          ),
          IconButton(
            icon: const Icon(Icons.delete_sweep_outlined),
            tooltip: 'Hapus Cache Lokal',
            onPressed: _kosongkanCache,
          ),
        ],
      ),
      body: FutureBuilder<List<Order>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.cloud_off, size: 56, color: Colors.grey),
                    const SizedBox(height: 12),
                    Text('${snapshot.error}', textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: _muatUlang,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            );
          }

          final data = snapshot.data ?? [];
          if (data.isEmpty) {
            return const Center(child: Text('Belum ada order yang tercatat'));
          }

          // Tugas Praktikum G.1: Pencarian berdasarkan kata kunci pada judul
          final kueri = _kataKunci.trim().toLowerCase();
          final hasilFilter = kueri.isEmpty
              ? data
              : data
                    .where((o) => o.judul.toLowerCase().contains(kueri))
                    .toList();

          return Column(
            children: [
              if (_pesanPeringatan != null)
                MaterialBanner(
                  backgroundColor: Colors.amber.shade100,
                  leading: const Icon(
                    Icons.warning_amber_rounded,
                    color: Colors.orange,
                  ),
                  content: Text(
                    _pesanPeringatan!,
                    style: const TextStyle(color: Colors.black87),
                  ),
                  actions: [
                    TextButton(
                      onPressed: _muatUlang,
                      child: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                child: TextField(
                  controller: _cariC,
                  decoration: InputDecoration(
                    hintText: 'Cari judul order...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _kataKunci.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _cariC.clear();
                              setState(() => _kataKunci = '');
                            },
                          )
                        : null,
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (v) => setState(() => _kataKunci = v),
                ),
              ),
              Expanded(
                child: hasilFilter.isEmpty
                    ? const Center(child: Text('Tidak ada order yang cocok'))
                    : RefreshIndicator(
                        onRefresh: _muatUlang,
                        child: ListView.separated(
                          itemCount: hasilFilter.length,
                          separatorBuilder: (_, _) => const Divider(height: 1),
                          itemBuilder: (context, i) {
                            final o = hasilFilter[i];
                            final indeksAsli = data.indexOf(o);
                            return ListTile(
                              leading: CircleAvatar(child: Text('${o.id}')),
                              title: Text(
                                o.judul,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Text(
                                'Plg ${o.idPelanggan} • ${o.keterangan}',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(
                                      Icons.edit_outlined,
                                      size: 20,
                                    ),
                                    tooltip: 'Ubah Order (PUT)',
                                    onPressed: () =>
                                        _editOrder(data, indeksAsli, o),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      size: 20,
                                      color: Colors.red,
                                    ),
                                    tooltip: 'Hapus Order (DELETE)',
                                    onPressed: () => _hapusOrder(data, o),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _kirimContoh,
        icon: const Icon(Icons.cloud_upload),
        label: const Text('Kirim Order'),
      ),
    );
  }
}
