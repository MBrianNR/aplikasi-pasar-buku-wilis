import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../auth/data/datasources/auth_remote_datasource.dart';
import '../../../../core/utils/api_exception.dart';
import '../models/buku_model.dart';

abstract class BukuRemoteDataSource {
  Future<List<BukuModel>> getBuku({String? kiosId});
  Future<BukuModel> createBuku(BukuModel buku);
  Future<BukuModel> updateBuku(BukuModel buku);
  Future<void> deleteBuku(int id);
}

class BukuRemoteDataSourceImpl implements BukuRemoteDataSource {
  final http.Client client;
  final AuthRemoteDataSource auth;

  BukuRemoteDataSourceImpl({required this.auth, http.Client? client})
      : client = client ?? http.Client();

  /// URL API backend. Bisa diganti saat run dengan --dart-define=API_URL=...
  String get baseUrl {
    const dariEnv = String.fromEnvironment('API_URL');
    final server = dariEnv.isNotEmpty
        ? dariEnv.replaceAll(RegExp(r'/+$'), '')
        : 'https://admin-pasar-buku-wilis-zp6q.vercel.app';
    return server.endsWith('/api') ? server : '$server/api';
  }

  Future<http.Response> _kirim(Future<http.Response> Function() panggil) async {
    try {
      return await panggil().timeout(const Duration(seconds: 8));
    } catch (_) {
      throw ApiException('Tidak bisa terhubung ke server ($baseUrl). Pastikan backend sudah berjalan.');
    }
  }

  dynamic _urai(http.Response res) {
    dynamic body;
    try {
      body = jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {
      body = null;
    }
    if (res.statusCode < 200 || res.statusCode >= 300) {
      final pesan = (body is Map && body['message'] is String)
          ? body['message'] as String
          : 'Permintaan gagal (${res.statusCode}).';
      throw ApiException(pesan);
    }
    return body;
  }

  @override
  Future<List<BukuModel>> getBuku({String? kiosId}) async {
    final semuaBuku = <BukuModel>[];
    var halaman = 1;
    var totalHalaman = 1;
    do {
      final uri = Uri.parse('$baseUrl/buku').replace(queryParameters: {
        'limit': '100',
        'page': '$halaman',
        if (kiosId != null && kiosId.isNotEmpty) 'kios_id': kiosId,
      });
      final res = await _kirim(() => client.get(uri));
      final body = _urai(res);
      if (body is! Map<String, dynamic> || body['data'] is! List) {
        throw const ApiException('Format data buku dari server tidak sesuai.');
      }
      semuaBuku.addAll((body['data'] as List)
          .map((e) => BukuModel.fromJson(e as Map<String, dynamic>)));
      final pagination = body['pagination'];
      if (pagination is Map && pagination['total_pages'] is num) {
        totalHalaman = (pagination['total_pages'] as num).toInt().clamp(1, 10000).toInt();
      }
      halaman++;
    } while (kiosId != null && kiosId.isNotEmpty && halaman <= totalHalaman);
    return semuaBuku;
  }

  @override
  Future<BukuModel> createBuku(BukuModel b) async {
    final token = await auth.getAccessToken();
    final res = await _kirim(() => client.post(
          Uri.parse('$baseUrl/pengunjung/toko/buku'),
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode(_payload(b)),
        ));
    return _bukuDariRespons(res);
  }

  @override
  Future<BukuModel> updateBuku(BukuModel b) async {
    final id = b.id;
    if (id == null) throw const ApiException('ID buku tidak ditemukan.');
    final token = await auth.getAccessToken();
    final res = await _kirim(() => client.put(
          Uri.parse('$baseUrl/pengunjung/toko/buku/$id'),
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode(_payload(b)),
        ));
    return _bukuDariRespons(res);
  }

  @override
  Future<void> deleteBuku(int id) async {
    final token = await auth.getAccessToken();
    final res = await _kirim(() => client.delete(
          Uri.parse('$baseUrl/pengunjung/toko/buku/$id'),
          headers: {'Accept': 'application/json', 'Authorization': 'Bearer $token'},
        ));
    _urai(res);
  }

  Map<String, dynamic> _payload(BukuModel b) => {
        'judul': b.judul,
        'penulis': b.penulis,
        'kategori': b.kategori,
        'kios_id': b.kiosId,
        'stok': b.jumlah,
        'harga': b.harga,
        'cover_url': b.coverUrl,
        'foto_tambahan_urls': b.fotoTambahanUrls,
        'deskripsi': b.deskripsi,
        'penerbit': b.penerbit,
        'tahun_terbit': b.tahunTerbit == null ? null : int.tryParse(b.tahunTerbit!),
        'kondisi_fisik': b.kondisiFisik,
        'jumlah_halaman': b.jumlahHalaman,
      };

  BukuModel _bukuDariRespons(http.Response res) {
    final body = _urai(res);
    if (body is! Map<String, dynamic> || body['data'] is! Map<String, dynamic>) {
      throw const ApiException('Format respons penyimpanan buku tidak sesuai.');
    }
    return BukuModel.fromJson(body['data'] as Map<String, dynamic>);
  }
}
