import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../../../../core/utils/api_exception.dart';
import '../models/user_model.dart';

abstract class AuthRemoteDataSource {
  UserModel? get currentUser;
  Future<void> initialize();
  Future<UserModel> loginWithEmail(String email, String password);
  Future<UserModel> register(String name, String email, String password);
  Future<UserModel> uploadProfilePhoto(String filePath);
  Future<Map<String, dynamic>?> getMyStore();
  Future<Map<String, dynamic>> uploadStoreDocument(String filePath);
  Future<Map<String, dynamic>> submitStoreApplication(Map<String, dynamic> data);
  Future<void> logout();
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  static const _tokenKey = 'pengunjung_auth_token';
  static const _userKey = 'pengunjung_auth_user';
  static const _secureStorage = FlutterSecureStorage();

  final http.Client client;
  final FlutterSecureStorage storage;
  UserModel? _currentUser;

  AuthRemoteDataSourceImpl({http.Client? client, FlutterSecureStorage? storage})
      : client = client ?? http.Client(),
        storage = storage ?? _secureStorage;

  @override
  UserModel? get currentUser => _currentUser;

  String get baseUrl {
    const authUrl = String.fromEnvironment('AUTH_API_URL');
    const apiUrl = String.fromEnvironment('API_URL');
    final configured = authUrl.isNotEmpty ? authUrl : apiUrl;
    final server = configured.isNotEmpty
        ? configured.replaceAll(RegExp(r'/+$'), '')
        : 'https://admin-pasar-buku-wilis-zp6q.vercel.app';
    return server.endsWith('/api') ? server : '$server/api';
  }

  String get blobBaseUrl {
    const configured = String.fromEnvironment('BLOB_API_URL');
    final server = configured.isNotEmpty
        ? configured.replaceAll(RegExp(r'/+$'), '')
        : 'https://admin-pasar-buku-wilis.vercel.app';
    return server;
  }

  @override
  Future<void> initialize() async {
    final token = await storage.read(key: _tokenKey);
    final encodedUser = await storage.read(key: _userKey);
    if (token == null || encodedUser == null || !_belumKedaluwarsa(token)) {
      await logout();
      return;
    }
    try {
      final json = jsonDecode(encodedUser);
      if (json is Map<String, dynamic>) _currentUser = UserModel.fromJson(json);
      final currentToken = token;
      if (_currentUser != null) {
        try {
          final response = await client.get(
            Uri.parse('$baseUrl/pengunjung/profile'),
            headers: {'Authorization': 'Bearer $currentToken', 'Accept': 'application/json'},
          ).timeout(const Duration(seconds: 12));
          final result = jsonDecode(utf8.decode(response.bodyBytes));
          if (response.statusCode == 200 && result is Map && result['data'] is Map && (result['data'] as Map)['user'] is Map) {
            _currentUser = UserModel.fromJson(Map<String, dynamic>.from((result['data'] as Map)['user'] as Map));
            await storage.write(key: _userKey, value: jsonEncode(_currentUser!.toJson()));
          }
        } catch (_) {
          // Gunakan sesi lokal jika jaringan sementara tidak tersedia.
        }
      }
    } catch (_) {
      await logout();
    }
  }

  bool _belumKedaluwarsa(String token) {
    try {
      final bagian = token.split('.');
      if (bagian.length != 3) return false;
      final payload = jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(bagian[1]))));
      final exp = payload is Map ? payload['exp'] : null;
      return exp is num && DateTime.now().millisecondsSinceEpoch < exp * 1000;
    } catch (_) {
      return false;
    }
  }

  Future<UserModel> _kirim(String endpoint, Map<String, String> body) async {
    http.Response response;
    try {
      response = await client
          .post(
            Uri.parse('$baseUrl/pengunjung/$endpoint'),
            headers: const {'Content-Type': 'application/json', 'Accept': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 15));
    } catch (_) {
      throw ApiException('Tidak dapat terhubung ke server. Periksa koneksi internet Anda.');
    }

    dynamic result;
    try {
      result = jsonDecode(utf8.decode(response.bodyBytes));
    } catch (_) {
      throw ApiException('Respons server tidak dapat dibaca.');
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = result is Map && result['message'] is String
          ? result['message'] as String
          : 'Permintaan gagal (${response.statusCode}).';
      throw ApiException(message);
    }

    if (result is! Map || result['data'] is! Map) {
      throw const ApiException('Format respons server tidak sesuai.');
    }
    final data = result['data'] as Map;
    final token = data['token'];
    final user = data['user'];
    if (token is! String || token.isEmpty || user is! Map) {
      throw const ApiException('Server tidak mengirim sesi akun yang valid.');
    }

    final model = UserModel.fromJson(Map<String, dynamic>.from(user));
    await storage.write(key: _tokenKey, value: token);
    await storage.write(key: _userKey, value: jsonEncode(model.toJson()));
    _currentUser = model;
    return model;
  }

  @override
  Future<UserModel> loginWithEmail(String email, String password) =>
      _kirim('login', {'email': email.trim(), 'password': password});

  @override
  Future<UserModel> register(String name, String email, String password) =>
      _kirim('register', {'nama': name.trim(), 'email': email.trim(), 'password': password});

  @override
  Future<UserModel> uploadProfilePhoto(String filePath) async {
    final token = await storage.read(key: _tokenKey);
    if (token == null || token.isEmpty) throw const ApiException('Sesi akun tidak ditemukan. Silakan masuk kembali.');
    final request = http.MultipartRequest('POST', Uri.parse('$blobBaseUrl/api/pengunjung/profile/photo'))
      ..headers['Authorization'] = 'Bearer $token'
      ..files.add(await http.MultipartFile.fromPath('photo', filePath));
    http.StreamedResponse streamed;
    try {
      streamed = await request.send().timeout(const Duration(seconds: 45));
    } catch (_) {
      throw const ApiException('Upload foto gagal. Periksa koneksi internet dan alamat server upload.');
    }
    final response = await http.Response.fromStream(streamed);
    dynamic result;
    try {
      result = jsonDecode(utf8.decode(response.bodyBytes));
    } catch (_) {
      throw const ApiException('Respons upload foto tidak dapat dibaca.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300 || result is! Map || result['success'] != true) {
      final message = result is Map && result['message'] is String ? result['message'] as String : 'Upload foto gagal (${response.statusCode}).';
      throw ApiException(message);
    }
    final data = result['data'];
    final url = data is Map ? data['foto_profil_url'] : null;
    if (url is! String || !url.startsWith('https://')) throw const ApiException('Server tidak mengirim URL foto profil yang valid.');
    final current = _currentUser;
    if (current == null) throw const ApiException('Data akun tidak ditemukan. Silakan masuk kembali.');
    _currentUser = UserModel(nama: current.nama, email: current.email, fotoProfilUrl: url);
    await storage.write(key: _userKey, value: jsonEncode(_currentUser!.toJson()));
    return _currentUser!;
  }

  Future<String> _authToken() async {
    final token = await storage.read(key: _tokenKey);
    if (token == null || token.isEmpty) throw const ApiException('Sesi akun tidak ditemukan. Silakan masuk kembali.');
    return token;
  }

  Map<String, dynamic> _decodeResponse(http.Response response) {
    dynamic result;
    try { result = jsonDecode(utf8.decode(response.bodyBytes)); }
    catch (_) { throw const ApiException('Respons server tidak dapat dibaca.'); }
    if (response.statusCode < 200 || response.statusCode >= 300 || result is! Map || result['success'] != true) {
      final message = result is Map && result['message'] is String ? result['message'] as String : 'Permintaan gagal (${response.statusCode}).';
      throw ApiException(message);
    }
    return Map<String, dynamic>.from(result);
  }

  @override
  Future<Map<String, dynamic>?> getMyStore() async {
    final token = await _authToken();
    try {
      final response = await client.get(Uri.parse('$baseUrl/pengunjung/toko'), headers: {
        'Authorization': 'Bearer $token', 'Accept': 'application/json',
      }).timeout(const Duration(seconds: 15));
      final result = _decodeResponse(response);
      final data = result['data'];
      final kios = data is Map ? data['kios'] : null;
      return kios is Map ? Map<String, dynamic>.from(kios) : null;
    } on ApiException { rethrow; }
    catch (_) { throw const ApiException('Tidak dapat memuat status toko. Periksa koneksi internet Anda.'); }
  }

  @override
  Future<Map<String, dynamic>> uploadStoreDocument(String filePath) async {
    final token = await _authToken();
    final request = http.MultipartRequest('POST', Uri.parse('$blobBaseUrl/api/pengunjung/toko/document'))
      ..headers['Authorization'] = 'Bearer $token'
      ..files.add(await http.MultipartFile.fromPath('document', filePath));
    try {
      final streamed = await request.send().timeout(const Duration(seconds: 45));
      final result = _decodeResponse(await http.Response.fromStream(streamed));
      final data = result['data'];
      if (data is! Map || data['dokumen_identitas_url'] is! String || data['dokumen_identitas_file_key'] is! String) {
        throw const ApiException('Server tidak mengirim data dokumen yang valid.');
      }
      return Map<String, dynamic>.from(data);
    } on ApiException { rethrow; }
    catch (_) { throw const ApiException('Upload dokumen gagal. Periksa koneksi dan alamat server upload.'); }
  }

  @override
  Future<Map<String, dynamic>> submitStoreApplication(Map<String, dynamic> data) async {
    final token = await _authToken();
    try {
      final response = await client.post(Uri.parse('$baseUrl/pengunjung/toko'),
        headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json', 'Accept': 'application/json'},
        body: jsonEncode(data)).timeout(const Duration(seconds: 20));
      final result = _decodeResponse(response);
      final kios = (result['data'] as Map?)?['kios'];
      if (kios is! Map) throw const ApiException('Data toko tidak diterima dari server.');
      return Map<String, dynamic>.from(kios);
    } on ApiException { rethrow; }
    catch (_) { throw const ApiException('Pengajuan toko gagal dikirim. Periksa koneksi internet Anda.'); }
  }

  @override
  Future<void> logout() async {
    _currentUser = null;
    await storage.delete(key: _tokenKey);
    await storage.delete(key: _userKey);
  }
}
