import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../../core/utils/api_exception.dart';
import '../../../auth/data/datasources/auth_remote_datasource.dart';
import '../../domain/entities/post_forum.dart';

class ForumRemoteDataSource {
  final AuthRemoteDataSource auth;
  final http.Client client;

  ForumRemoteDataSource(this.auth, {http.Client? client}) : client = client ?? http.Client();

  Future<List<PostForum>> getPosts() async {
    final headers = <String, String>{'Accept': 'application/json'};
    if (auth.currentUser != null) {
      try {
        headers['Authorization'] = 'Bearer ${await auth.getAccessToken()}';
      } catch (_) {
        // Membaca topik yang sudah disetujui tetap tersedia tanpa sesi.
      }
    }
    final result = await _request(() => client.get(Uri.parse('${auth.baseUrl}/pengunjung/forum'), headers: headers));
    final rows = result['data'] is Map ? (result['data'] as Map)['topik'] : null;
    if (rows is! List) throw const ApiException('Daftar topik dari server tidak valid.');
    return rows.whereType<Map>().map((row) => _postFromJson(Map<String, dynamic>.from(row))).toList();
  }

  Future<PostForum> createPost(PostForum post) async {
    final token = await auth.getAccessToken();
    final result = await _request(() => client.post(
          Uri.parse('${auth.baseUrl}/pengunjung/forum'),
          headers: _headers(token),
          body: jsonEncode({'judul': post.judul, 'isi': post.isi}),
        ));
    final row = result['data'] is Map ? (result['data'] as Map)['topik'] : null;
    if (row is! Map) throw const ApiException('Server tidak mengembalikan topik yang dibuat.');
    return _postFromJson(Map<String, dynamic>.from(row));
  }

  Future<List<KomentarForum>> getReplies(int postId) async {
    final headers = <String, String>{'Accept': 'application/json'};
    if (auth.currentUser != null) {
      try {
        headers['Authorization'] = 'Bearer ${await auth.getAccessToken()}';
      } catch (_) {}
    }
    final result = await _request(() => client.get(
          Uri.parse('${auth.baseUrl}/pengunjung/forum/$postId/balasan'),
          headers: headers,
        ));
    final rows = result['data'] is Map ? (result['data'] as Map)['balasan'] : null;
    if (rows is! List) throw const ApiException('Daftar balasan dari server tidak valid.');
    return rows.whereType<Map>().map((row) => _replyFromJson(Map<String, dynamic>.from(row))).toList();
  }

  Future<KomentarForum> addReply(int postId, String isi) async {
    final token = await auth.getAccessToken();
    final result = await _request(() => client.post(
          Uri.parse('${auth.baseUrl}/pengunjung/forum/$postId/balasan'),
          headers: _headers(token),
          body: jsonEncode({'isi': isi}),
        ));
    final row = result['data'] is Map ? (result['data'] as Map)['balasan'] : null;
    if (row is! Map) throw const ApiException('Server tidak mengembalikan balasan yang dikirim.');
    return _replyFromJson(Map<String, dynamic>.from(row));
  }

  Map<String, String> _headers(String token) => {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      };

  Future<Map<String, dynamic>> _request(Future<http.Response> Function() send) async {
    try {
      final response = await send().timeout(const Duration(seconds: 20));
      dynamic decoded;
      try {
        decoded = jsonDecode(utf8.decode(response.bodyBytes));
      } catch (_) {
        throw const ApiException('Respons server forum tidak dapat dibaca.');
      }
      if (response.statusCode < 200 || response.statusCode >= 300 || decoded is! Map || decoded['success'] != true) {
        final message = decoded is Map && decoded['message'] is String
            ? decoded['message'] as String
            : 'Permintaan forum gagal (${response.statusCode}).';
        throw ApiException(message);
      }
      return Map<String, dynamic>.from(decoded);
    } on ApiException {
      rethrow;
    } catch (_) {
      throw const ApiException('Tidak dapat terhubung ke server forum. Periksa koneksi internet.');
    }
  }

  PostForum _postFromJson(Map<String, dynamic> json) => PostForum(
        id: _int(json['id']),
        judul: '${json['judul'] ?? ''}',
        nama: '${json['username'] ?? 'Pengunjung'}',
        waktu: _waktu(json['created_at_epoch_ms']),
        avatar: _avatar(json['foto_profil_url']),
        isi: '${json['isi'] ?? ''}',
        komentar: _int(json['jumlah_balasan']),
        status: '${json['status'] ?? 'disetujui'}',
      );

  KomentarForum _replyFromJson(Map<String, dynamic> json) => KomentarForum(
        id: _int(json['id']),
        nama: '${json['username'] ?? 'Pengunjung'}',
        kios: '',
        waktu: _waktu(json['created_at_epoch_ms']),
        avatar: _avatar(json['foto_profil_url']),
        isi: '${json['isi'] ?? ''}',
      );

  String _avatar(dynamic value) => value is String && value.startsWith('https://')
      ? value
      : 'assets/images/avatar_default.jpg';

  int _int(dynamic value) => value is num ? value.toInt() : int.tryParse('$value') ?? 0;

  String _waktu(dynamic value) {
    final millis = _int(value);
    if (millis <= 0) return 'Baru saja';
    final date = DateTime.fromMillisecondsSinceEpoch(millis).toLocal();
    final now = DateTime.now();
    final datePart = '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
    final timePart = '${date.hour.toString().padLeft(2, '0')}.${date.minute.toString().padLeft(2, '0')}';
    return date.year == now.year && date.month == now.month && date.day == now.day ? 'Hari ini, $timePart' : '$datePart, $timePart';
  }
}
