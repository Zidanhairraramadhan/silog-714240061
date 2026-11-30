import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:sembast/sembast_io.dart';
import 'package:sembast_web/sembast_web.dart';

import '../model/order.dart';

class GagalApi implements Exception {
  final String pesan;
  final int? kode;
  GagalApi(this.pesan, {this.kode});

  @override
  String toString() => pesan;
}

class OrderApi {
  static const _basis = 'https://jsonplaceholder.typicode.com';
  static const _batasWaktu = Duration(seconds: 12);

  final http.Client _client;
  OrderApi({http.Client? client}) : _client = client ?? http.Client();

  Future<http.Response> _jalankan(
    Future<http.Response> Function() panggilan, {
    required String pesanTimeout,
  }) async {
    try {
      return await panggilan().timeout(_batasWaktu);
    } on SocketException {
      throw GagalApi('Tidak ada koneksi internet');
    } on http.ClientException {
      throw GagalApi('Tidak ada koneksi internet');
    } on TimeoutException {
      throw GagalApi(pesanTimeout);
    }
  }

  Never _periksaErrorStatus(int kode, String pesanDefault) {
    if (kode == 404) {
      throw GagalApi('Data order tidak ditemukan', kode: 404);
    } else if (kode >= 500) {
      throw GagalApi(
        'Server sedang bermasalah, coba beberapa saat lagi',
        kode: kode,
      );
    } else {
      throw GagalApi(pesanDefault, kode: kode);
    }
  }

  /// GET - Mengambil daftar order dari layanan web
  Future<List<Order>> ambilDaftar({int limit = 10}) async {
    final url = Uri.parse('$_basis/posts?_limit=$limit');
    final res = await _jalankan(
      () => _client.get(url),
      pesanTimeout: 'Waktu tunggu habis, periksa jaringan Anda',
    );

    if (res.statusCode == 200) {
      try {
        final data = jsonDecode(res.body) as List<dynamic>;
        return data
            .map((e) => Order.fromJson(e as Map<String, dynamic>))
            .toList();
      } on FormatException {
        throw GagalApi('Format data dari server tidak sesuai');
      } on TypeError {
        throw GagalApi('Format data dari server tidak sesuai');
      }
    }
    _periksaErrorStatus(res.statusCode, 'Permintaan ditolak server');
  }

  /// POST - Mengirim order baru ke layanan web
  Future<Order> kirimOrder(Order order) async {
    final url = Uri.parse('$_basis/posts');
    final res = await _jalankan(
      () => _client.post(
        url,
        headers: {'Content-Type': 'application/json; charset=UTF-8'},
        body: jsonEncode(order.toJson()),
      ),
      pesanTimeout: 'Waktu tunggu habis saat mengirim order',
    );

    if (res.statusCode == 201 || res.statusCode == 200) {
      try {
        return Order.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
      } on FormatException {
        throw GagalApi('Format data dari server tidak sesuai');
      }
    }
    _periksaErrorStatus(res.statusCode, 'Gagal mengirim order');
  }

  /// PUT - Memperbarui data order yang sudah ada (Tugas Praktikum G.2)
  Future<Order> perbaruiOrder(Order order) async {
    if (order.id == null) {
      throw GagalApi('Order tanpa id tidak dapat diperbarui');
    }
    final url = Uri.parse('$_basis/posts/${order.id}');
    final res = await _jalankan(
      () => _client.put(
        url,
        headers: {'Content-Type': 'application/json; charset=UTF-8'},
        body: jsonEncode({'id': order.id, ...order.toJson()}),
      ),
      pesanTimeout: 'Waktu tunggu habis saat memperbarui order',
    );

    if (res.statusCode == 200) {
      try {
        return Order.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
      } on FormatException {
        throw GagalApi('Format data dari server tidak sesuai');
      }
    }
    _periksaErrorStatus(res.statusCode, 'Gagal memperbarui order');
  }

  /// DELETE - Menghapus order berdasarkan id (Tugas Praktikum G.2)
  Future<void> hapusOrder(int id) async {
    final url = Uri.parse('$_basis/posts/$id');
    final res = await _jalankan(
      () => _client.delete(url),
      pesanTimeout: 'Waktu tunggu habis saat menghapus order',
    );

    if (res.statusCode == 200 || res.statusCode == 204) {
      return;
    }
    _periksaErrorStatus(res.statusCode, 'Gagal menghapus order');
  }

  void tutup() => _client.close();
}

/// Cadangan lokal berbasis Sembast untuk sinkronisasi offline (Bagian F)
class OrderCache {
  static final OrderCache instance = OrderCache._();
  OrderCache._();

  Database? _db;
  final _store = intMapStoreFactory.store('order_cache');

  Future<Database> get _database async {
    if (_db != null) return _db!;
    if (kIsWeb) {
      _db = await databaseFactoryWeb.openDatabase('silog.db');
    } else {
      final dir = await getApplicationDocumentsDirectory();
      _db = await databaseFactoryIo.openDatabase('${dir.path}/silog.db');
    }
    return _db!;
  }

  Future<void> simpanSemua(List<Order> daftar) async {
    final db = await _database;
    await db.transaction((txn) async {
      await _store.delete(txn);
      for (final o in daftar) {
        await _store.add(txn, {'id': o.id, ...o.toJson()});
      }
    });
  }

  Future<List<Order>> ambilSemua() async {
    final db = await _database;
    final rekaman = await _store.find(db);
    return rekaman
        .map((r) => Order.fromJson(Map<String, dynamic>.from(r.value)))
        .toList();
  }

  Future<void> kosongkan() async {
    final db = await _database;
    await _store.delete(db);
  }
}
