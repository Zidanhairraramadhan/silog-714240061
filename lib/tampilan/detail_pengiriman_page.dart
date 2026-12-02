import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../data/layanan_lokasi.dart';
import '../model/pengiriman.dart';

class DetailPengirimanPage extends StatefulWidget {
  final Pengiriman pengiriman;

  const DetailPengirimanPage({super.key, required this.pengiriman});

  @override
  State<DetailPengirimanPage> createState() => _DetailPengirimanPageState();
}

class _DetailPengirimanPageState extends State<DetailPengirimanPage> {
  final _layananLokasi = LayananLokasi();
  final _pemilihFoto = ImagePicker();
  bool _sedangProsesLokasi = false;

  Widget _baris(String label, String nilai) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(label, style: const TextStyle(color: Colors.grey)),
          ),
          const Text(': '),
          Expanded(child: Text(nilai)),
        ],
      ),
    );
  }

  /// Tugas Praktikum F.2: Catat koordinat saat status diubah menjadi Diterima
  Future<void> _tandaiDiterima() async {
    setState(() => _sedangProsesLokasi = true);
    try {
      final posisi = await _layananLokasi.posisiSekarang();
      if (!mounted) return;
      setState(() {
        widget.pengiriman.ubahStatus('Diterima');
        widget.pengiriman.latitudeTerima = posisi.latitude;
        widget.pengiriman.longitudeTerima = posisi.longitude;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Status Diterima & koordinat tercatat (${posisi.latitude.toStringAsFixed(4)}, ${posisi.longitude.toStringAsFixed(4)})',
          ),
        ),
      );
    } on LokasiDitolak catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.pesan)));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal membaca lokasi: $e')));
    } finally {
      if (mounted) setState(() => _sedangProsesLokasi = false);
    }
  }

  /// Tugas Praktikum F.3: Ambil foto bukti serah terima dengan image_picker
  Future<void> _ambilFotoBukti() async {
    try {
      final foto = await _pemilihFoto.pickImage(
        source: ImageSource.camera,
        maxWidth: 1200,
      );
      if (foto == null) return;
      final bytes = await foto.readAsBytes();
      if (!mounted) return;
      setState(() => widget.pengiriman.fotoBuktiBytes = bytes);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Foto bukti serah terima tersimpan')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal mengambil foto: $e')));
    }
  }

  Future<void> _konfirmasiHapus() async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Konfirmasi Hapus'),
        content: Text(
          'Apakah Anda yakin ingin menghapus pengiriman ${widget.pengiriman.resi}?',
        ),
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

    if (yakin == true && mounted) {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.pengiriman;
    final tgl = p.tanggalKirim;

    return Scaffold(
      appBar: AppBar(
        title: Text(p.resi),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete, color: Colors.red),
            tooltip: 'Hapus Pengiriman',
            onPressed: _konfirmasiHapus,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Informasi Pengiriman',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const Divider(height: 24),
            _baris('Nomor Resi', p.resi),
            _baris('Status', p.status),
            _baris('Gudang Asal', p.asal.nama),
            _baris('Kota Tujuan', p.kotaTujuan),
            _baris('Tanggal Kirim', '${tgl.day}/${tgl.month}/${tgl.year}'),
            if (p.latitudeTerima != null && p.longitudeTerima != null)
              _baris(
                'Koordinat Terima',
                '${p.latitudeTerima!.toStringAsFixed(6)}, '
                    '${p.longitudeTerima!.toStringAsFixed(6)}',
              ),
            const SizedBox(height: 16),
            Text(
              'Rincian Barang',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const Divider(height: 24),
            _baris('Kode Barang', p.barang.kode),
            _baris('Nama Barang', p.barang.nama),
            _baris('Jumlah', '${p.jumlah} ${p.barang.satuan}'),
            if (p.barang.beratKg > 0)
              _baris('Berat Barang', '${p.barang.beratKg} kg'),
            _baris('Nilai Barang', 'Rp${p.nilaiBarang.toStringAsFixed(0)}'),
            const SizedBox(height: 16),
            Text(
              'Bukti Serah Terima',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const Divider(height: 24),
            if (p.fotoBuktiBytes != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(
                  p.fotoBuktiBytes!,
                  height: 200,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 12),
            ],
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _ambilFotoBukti,
                icon: const Icon(Icons.camera_alt),
                label: Text(
                  p.fotoBuktiBytes == null
                      ? 'Ambil Foto Bukti Serah Terima'
                      : 'Ganti Foto Bukti Serah Terima',
                ),
              ),
            ),
            if (p.status != 'Diterima') ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _sedangProsesLokasi ? null : _tandaiDiterima,
                  icon: _sedangProsesLokasi
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.check_circle),
                  label: const Text('Tandai Diterima (Catat Lokasi)'),
                ),
              ),
            ],
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back),
                label: const Text('Kembali ke Daftar'),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red,
                  side: const BorderSide(color: Colors.red),
                ),
                onPressed: _konfirmasiHapus,
                icon: const Icon(Icons.delete),
                label: const Text('Hapus Pengiriman'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
