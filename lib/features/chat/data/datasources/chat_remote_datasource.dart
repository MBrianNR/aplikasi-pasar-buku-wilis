import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../../core/utils/api_exception.dart';
import '../../../auth/data/datasources/auth_remote_datasource.dart';

class ChatRemoteDataSource {
  final AuthRemoteDataSource auth;
  final http.Client client;
  ChatRemoteDataSource(this.auth, {http.Client? client}) : client = client ?? http.Client();

  Future<Map<String, dynamic>> _request(String method, String path, {Map<String, dynamic>? body}) async {
    final token = await auth.getAccessToken();
    final uri = Uri.parse('${auth.baseUrl}/pengunjung/chat$path');
    final headers = {'Authorization': 'Bearer $token', 'Accept': 'application/json', 'Content-Type': 'application/json'};
    final response = switch (method) {
      'GET' => await client.get(uri, headers: headers).timeout(const Duration(seconds: 15)),
      'POST' => await client.post(uri, headers: headers, body: jsonEncode(body ?? {})).timeout(const Duration(seconds: 15)),
      _ => throw const ApiException('Metode chat tidak didukung.'),
    };
    dynamic json;
    try { json = jsonDecode(utf8.decode(response.bodyBytes)); } catch (_) { throw const ApiException('Respons chat server tidak dapat dibaca.'); }
    if (response.statusCode < 200 || response.statusCode >= 300 || json is! Map || json['success'] != true) {
      throw ApiException(json is Map && json['message'] is String ? json['message'] as String : 'Permintaan chat gagal (${response.statusCode}).');
    }
    return Map<String, dynamic>.from(json['data'] as Map? ?? const {});
  }

  Future<Map<String, dynamic>> bukaPercakapan(String kiosId) async {
    final data = await _request('POST', '/percakapan', body: {'kios_id': kiosId});
    final id = int.tryParse('${data['percakapan_id']}');
    if (id == null) throw const ApiException('ID percakapan tidak diterima dari server.');
    return {...data, 'percakapan_id': id};
  }
  Future<List<Map<String, dynamic>>> daftarPercakapan() async {
    final rows = (await _request('GET', '/percakapan'))['percakapan'];
    return rows is List ? rows.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList() : [];
  }
  Future<List<Map<String, dynamic>>> daftarPesan(int id) async {
    final rows = (await _request('GET', '/percakapan/$id/pesan'))['pesan'];
    return rows is List ? rows.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList() : [];
  }
  Future<String> uploadFotoChat(String filePath) => auth.uploadBookPhoto(filePath);

  Future<void> kirimPesan(int id, String text) async {
    await _request('POST', '/percakapan/$id/pesan', body: {'isi': text});
  }

  Future<String> rekomendasiBuku({required String pesan, required List<Map<String, String>> riwayat}) async {
    final data = await _request('POST', '/rekomendasi', body: {
      'pesan': pesan,
      'riwayat': riwayat,
    });
    final jawaban = data['jawaban'];
    if (jawaban is! String || jawaban.trim().isEmpty) {
      throw const ApiException('Asisten belum mengirim jawaban. Silakan coba lagi.');
    }
    return jawaban.trim();
  }
}
