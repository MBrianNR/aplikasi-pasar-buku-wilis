import 'package:flutter/foundation.dart';

import '../../../../core/utils/api_exception.dart';
import '../../domain/entities/user.dart';
import '../../domain/usecases/get_current_user_usecase.dart';
import '../../domain/usecases/login_google_usecase.dart';
import '../../domain/usecases/login_usecase.dart';
import '../../domain/usecases/logout_usecase.dart';
import '../../domain/usecases/register_usecase.dart';

class AuthViewModel extends ChangeNotifier {
  final LoginUseCase loginUseCase;
  final RegisterUseCase registerUseCase;
  final LogoutUseCase logoutUseCase;
  final GetCurrentUserUseCase getCurrentUserUseCase;
  final LoginGoogleUseCase? loginGoogleUseCase;

  User _currentUser = User.guest;
  bool _isLoading = false;
  String? _errorMessage;
  late final Future<void> ready;
  String jenisKelamin = 'Pilih Jenis Kelamin';
  String tanggalLahir = 'Pilih Tanggal Lahir';
  String nomorTelepon = 'Masukkan Nomor Telepon';
  String kataSandi = '••••••••';
  String? fotoProfilPath;
  Set<String> kategoriFavorit = {};

  AuthViewModel({
    required this.loginUseCase,
    required this.registerUseCase,
    required this.logoutUseCase,
    required this.getCurrentUserUseCase,
    this.loginGoogleUseCase,
  }) {
    _currentUser = getCurrentUserUseCase.execute();
    ready = _pulihkanSesi();
  }

  User get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// Data profil yang hanya disimpan di perangkat (belum ada di backend).
  /// Harus dibersihkan setiap pergantian sesi supaya tidak terbawa ke akun lain.
  void _resetProfilLokal() {
    jenisKelamin = 'Pilih Jenis Kelamin';
    tanggalLahir = 'Pilih Tanggal Lahir';
    nomorTelepon = 'Masukkan Nomor Telepon';
    kataSandi = '••••••••';
    fotoProfilPath = null;
    kategoriFavorit = {};
  }

  Future<void> _pulihkanSesi() async {
    try {
      await getCurrentUserUseCase.initialize();
      _currentUser = getCurrentUserUseCase.execute();
    } catch (_) {
      _currentUser = User.guest;
    }
    notifyListeners();
  }

  void updateProfile({
    required String nama,
    required String email,
    required String jenisKelamin,
    required String tanggalLahir,
    required String nomorTelepon,
    required String kataSandi,
    required String? fotoProfilPath,
    required Set<String> kategoriFavorit,
  }) {
    _currentUser = User(nama: nama.trim(), email: email.trim(), fotoProfilUrl: _currentUser.fotoProfilUrl);
    this.jenisKelamin = jenisKelamin;
    this.tanggalLahir = tanggalLahir;
    this.nomorTelepon = nomorTelepon;
    this.kataSandi = kataSandi;
    this.fotoProfilPath = fotoProfilPath;
    this.kategoriFavorit = Set.of(kategoriFavorit);
    notifyListeners();
  }

  Future<void> uploadProfilePhoto(String filePath) async {
    final updated = await getCurrentUserUseCase.repository.uploadProfilePhoto(filePath);
    _currentUser = updated;
    fotoProfilPath = filePath;
    notifyListeners();
  }

  Future<bool> login(String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final user = await loginUseCase.execute(email, password);
      _resetProfilLokal();
      _currentUser = user;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Login lewat akun Google. Mengembalikan `true` jika berhasil.
  /// Jika pengguna hanya membatalkan, hasilnya `false` dan [errorMessage]
  /// tetap `null` (jadi UI tidak menampilkan pesan error).
  Future<bool> loginWithGoogle() => _loginGoogle((u) => u.execute());

  /// Web: menukar ID token dari tombol Google dengan sesi aplikasi.
  Future<bool> loginWithGoogleToken(String idToken) => _loginGoogle((u) => u.executeWithToken(idToken));

  /// Web: aliran ID token yang dihasilkan tombol Google.
  Stream<String> get googleWebTokens => loginGoogleUseCase?.webTokens ?? const Stream<String>.empty();

  Future<bool> _loginGoogle(Future<User> Function(LoginGoogleUseCase) aksi) async {
    final useCase = loginGoogleUseCase;
    if (useCase == null) {
      _errorMessage = 'Masuk dengan Google belum dikonfigurasi.';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final user = await aksi(useCase);
      _resetProfilLokal();
      _currentUser = user;
      _isLoading = false;
      notifyListeners();
      return true;
    } on LoginDibatalkanException {
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final user = await registerUseCase.execute(
        name: name,
        email: email,
        password: password,
      );
      _resetProfilLokal();
      _currentUser = user;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    await logoutUseCase.execute();
    _resetProfilLokal();
    _currentUser = getCurrentUserUseCase.execute();
    notifyListeners();
  }
}
