import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart' show MediaType;

import '../../../../core/config/google_config.dart';
import '../../../../core/utils/api_exception.dart';
import '../models/user_model.dart';

abstract class AuthRemoteDataSource {
  UserModel? get currentUser;
  String get baseUrl;
  Future<String> getAccessToken();
  Future<void> initialize();
  Future<UserModel> loginWithEmail(String email, String password);
  Future<UserModel> loginWithGoogle();
  Future<UserModel> loginWithGoogleToken(String idToken);
  Stream<String> get googleWebTokens;
  Future<UserModel> register(String name, String email, String password);
  Future<UserModel> uploadProfilePhoto(String filePath);
  Future<Map<String, dynamic>?> getMyStore();
  Future<void> updateMyStoreOperationalStatus(String status);
  Future<Map<String, dynamic>> updateMyStoreProfile(Map<String, dynamic> profile);
  Future<Map<String, dynamic>> uploadStorePhoto(String filePath);
  Future<Map<String, dynamic>> uploadStoreDocument(String filePath);
  Future<String> uploadBookPhoto(String filePath);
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
  bool _googleSiap = false;
  Future<void>? _googleInit;
  bool _mendengarWeb = false;
  final StreamController<String> _webTokens = StreamController<String>.broadcast();

  AuthRemoteDataSourceImpl({http.Client? client, FlutterSecureStorage? storage})
      : client = client ?? http.Client(),
        storage = storage ?? _secureStorage;

  @override
  UserModel? get currentUser => _currentUser;

  @override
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
      await _bersihkanSesi();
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
      await _bersihkanSesi();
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

  /// Google Sign-In (paket google_sign_in 7.x) wajib di-`initialize` sekali
  /// sebelum dipakai. Dilakukan malas (saat pertama kali dibutuhkan) supaya
  /// `main.dart` tidak perlu diubah.
  ///
  /// `GOOGLE_SERVER_CLIENT_ID` = OAuth client ID bertipe **Web application**
  /// dari Google Cloud Console (bukan client ID Android). Contoh menjalankan:
  /// `flutter run --dart-define=GOOGLE_SERVER_CLIENT_ID=xxxx.apps.googleusercontent.com`
  ///
  /// Di Android nilai ini dipakai sebagai `serverClientId`; di web sebagai
  /// `clientId` (web tidak mendukung `serverClientId`).
  Future<void> _siapkanGoogle() {
    if (_googleSiap) return Future<void>.value();
    // Satu proses inisialisasi dipakai bersama supaya pemanggilan beruntun
    // (mis. tombol ditekan dua kali) tidak memanggil initialize() dua kali.
    return _googleInit ??= _inisialisasiGoogle().whenComplete(() {
      if (!_googleSiap) _googleInit = null; // gagal -> boleh dicoba lagi
    });
  }

  Future<void> _inisialisasiGoogle() async {
    if (!GoogleConfig.isValid) {
      throw const ApiException(
        'Google Client ID belum diisi dengan benar. Buka lib/core/config/google_config.dart '
        'lalu tempel Client ID Web lengkap (berakhiran .apps.googleusercontent.com).',
      );
    }
    const configured = GoogleConfig.webClientId;
    await GoogleSignIn.instance.initialize(
      clientId: kIsWeb ? configured : null,
      serverClientId: !kIsWeb ? configured : null,
    );
    _googleSiap = true;
  }

  /// Khusus web: tombol Google dirender oleh Google sendiri, jadi hasil login
  /// datang lewat stream ini (berisi ID token). Error dipetakan ke
  /// [ApiException] / [LoginDibatalkanException].
  @override
  Stream<String> get googleWebTokens {
    _mulaiDengarWeb();
    return _webTokens.stream;
  }

  Future<void> _mulaiDengarWeb() async {
    if (_mendengarWeb) return;
    _mendengarWeb = true;
    try {
      await _siapkanGoogle();
    } catch (e) {
      debugPrint('Inisialisasi Google Sign-In gagal: $e');
      _mendengarWeb = false;
      _webTokens.addError(e is ApiException
          ? e
          : const ApiException(
              'Konfigurasi Google Sign-In belum benar. Periksa Web Client ID di google_config.dart.',
            ));
      return;
    }
    GoogleSignIn.instance.authenticationEvents.listen(
      (event) {
        if (event is GoogleSignInAuthenticationEventSignIn) {
          final token = event.user.authentication.idToken;
          if (token != null && token.isNotEmpty) {
            _webTokens.add(token);
          } else {
            _webTokens.addError(const ApiException('Google tidak mengirim token identitas.'));
          }
        }
      },
      onError: (Object e) {
        debugPrint('Google authenticationEvents error: $e');
        if (e is GoogleSignInException && e.code == GoogleSignInExceptionCode.canceled) {
          _webTokens.addError(const LoginDibatalkanException());
        } else {
          _webTokens.addError(const ApiException('Masuk dengan Google gagal. Silakan coba lagi.'));
        }
      },
    );
  }

  /// Alur: pilih akun Google di perangkat -> ambil ID token -> kirim ke
  /// backend (`POST /api/pengunjung/google`) -> backend memverifikasi token
  /// ke Google lalu membalas `{ data: { token, user } }` seperti login email.
  @override
  Future<UserModel> loginWithGoogle() async {
    String? idToken;
    try {
      await _siapkanGoogle();
      if (!GoogleSignIn.instance.supportsAuthenticate()) {
        throw const ApiException(
          'Masuk dengan Google belum didukung di platform ini. Jalankan aplikasi di Android.',
        );
      }
      final akun = await GoogleSignIn.instance.authenticate();
      idToken = akun.authentication.idToken;
    } on GoogleSignInException catch (e) {
      debugPrint('GoogleSignInException: ${e.code} ${e.description}');
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw const LoginDibatalkanException();
      }
      if (e.code == GoogleSignInExceptionCode.clientConfigurationError) {
        throw const ApiException(
          'Konfigurasi Google Sign-In belum benar. Periksa SHA-1, package name, dan GOOGLE_SERVER_CLIENT_ID.',
        );
      }
      throw const ApiException('Masuk dengan Google gagal. Silakan coba lagi.');
    }

    if (idToken == null || idToken.isEmpty) {
      throw const ApiException(
        'Google tidak mengirim token identitas. Pastikan GOOGLE_SERVER_CLIENT_ID (Web client ID) sudah diatur.',
      );
    }
    return loginWithGoogleToken(idToken);
  }

  /// Menukar Google ID token dengan sesi aplikasi (JWT) dari backend.
  @override
  Future<UserModel> loginWithGoogleToken(String idToken) =>
      _kirim('google', {'id_token': idToken});

  @override
  Future<UserModel> register(String name, String email, String password) =>
      _kirim('register', {'nama': name.trim(), 'email': email.trim(), 'password': password});

  @override
  Future<UserModel> uploadProfilePhoto(String filePath) async {
    final token = await storage.read(key: _tokenKey);
    if (token == null || token.isEmpty) throw const ApiException('Sesi akun tidak ditemukan. Silakan masuk kembali.');
    final http.MultipartFile berkas;
    try {
      berkas = await _berkasFoto(filePath);
    } catch (_) {
      throw const ApiException('Foto tidak dapat dibaca. Coba pilih foto lain.');
    }
    final request = http.MultipartRequest('POST', Uri.parse('$blobBaseUrl/api/pengunjung/profile/photo'))
      ..headers['Authorization'] = 'Bearer $token'
      ..files.add(berkas);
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

  @override
  Future<String> getAccessToken() => _authToken();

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
  Future<void> updateMyStoreOperationalStatus(String status) async {
    final token = await _authToken();
    try {
      final response = await client.patch(
        Uri.parse('$baseUrl/pengunjung/toko/status'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({'status_operasional': status}),
      ).timeout(const Duration(seconds: 15));
      _decodeResponse(response);
    } on ApiException {
      rethrow;
    } catch (_) {
      throw const ApiException('Status toko gagal disimpan. Periksa koneksi internet Anda.');
    }
  }

  @override
  Future<Map<String, dynamic>> updateMyStoreProfile(Map<String, dynamic> profile) async {
    final token = await _authToken();
    try {
      final response = await client.put(
        Uri.parse('$baseUrl/pengunjung/toko/profile'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode(profile),
      ).timeout(const Duration(seconds: 20));
      final result = _decodeResponse(response);
      final kios = (result['data'] as Map?)?['kios'];
      if (kios is! Map) throw const ApiException('Data toko tidak diterima dari server.');
      return Map<String, dynamic>.from(kios);
    } on ApiException {
      rethrow;
    } catch (_) {
      throw const ApiException('Profil toko gagal disimpan. Periksa koneksi internet Anda.');
    }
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
  Future<Map<String, dynamic>> uploadStorePhoto(String filePath) async {
    final token = await _authToken();
    final request = http.MultipartRequest('POST', Uri.parse('$blobBaseUrl/api/pengunjung/toko/photo'))
      ..headers['Authorization'] = 'Bearer $token'
      ..files.add(await _berkasFoto(filePath));
    try {
      final streamed = await request.send().timeout(const Duration(seconds: 45));
      final result = _decodeResponse(await http.Response.fromStream(streamed));
      final data = result['data'];
      if (data is! Map || data['foto_toko_url'] is! String || data['foto_toko_file_key'] is! String) {
        throw const ApiException('Server tidak mengirim data foto toko yang valid.');
      }
      return Map<String, dynamic>.from(data);
    } on ApiException { rethrow; }
    catch (_) { throw const ApiException('Upload foto toko gagal. Periksa koneksi dan alamat server upload.'); }
  }

  @override
  Future<String> uploadBookPhoto(String filePath) async {
    final token = await _authToken();
    final request = http.MultipartRequest('POST', Uri.parse('$blobBaseUrl/api/pengunjung/toko/buku/photo'))
      ..headers['Authorization'] = 'Bearer $token'
      ..files.add(await _berkasFoto(filePath));
    try {
      final streamed = await request.send().timeout(const Duration(seconds: 45));
      final result = _decodeResponse(await http.Response.fromStream(streamed));
      final data = result['data'];
      final url = data is Map ? data['url'] : null;
      if (url is! String || !url.startsWith('https://')) {
        throw const ApiException('Server tidak mengirim URL foto buku yang valid.');
      }
      return url;
    } on ApiException {
      rethrow;
    } catch (_) {
      throw const ApiException('Upload foto buku gagal. Periksa koneksi dan alamat server upload.');
    }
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

  /// Android/iOS: [path] adalah path file biasa. Web: `image_picker` memberi URL
  /// `blob:` dan `MultipartFile.fromPath` tidak didukung, jadi byte-nya dibaca
  /// lewat HTTP client lalu dikirim dengan content-type yang benar.
  Future<http.MultipartFile> _berkasFoto(String path) async {
    if (!kIsWeb) return http.MultipartFile.fromPath('photo', path);
    final bytes = await client.readBytes(Uri.parse(path));
    final png = bytes.length > 4 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47;
    return http.MultipartFile.fromBytes(
      'photo',
      bytes,
      filename: png ? 'foto.png' : 'foto.jpg',
      contentType: MediaType('image', png ? 'png' : 'jpeg'),
    );
  }

  Future<void> _bersihkanSesi() async {
    _currentUser = null;
    await storage.delete(key: _tokenKey);
    await storage.delete(key: _userKey);
  }

  @override
  Future<void> logout() async {
    await _bersihkanSesi();
    // Keluar juga dari sesi Google di perangkat supaya login berikutnya
    // menampilkan pemilihan akun lagi. Gagal di sini tidak boleh menghalangi logout.
    try {
      await _siapkanGoogle();
      await GoogleSignIn.instance.signOut();
    } catch (_) {}
  }
}
