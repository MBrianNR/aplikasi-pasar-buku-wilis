import 'package:flutter/foundation.dart';

import '../../domain/entities/user.dart';
import '../../domain/usecases/get_current_user_usecase.dart';
import '../../domain/usecases/login_usecase.dart';
import '../../domain/usecases/logout_usecase.dart';
import '../../domain/usecases/register_usecase.dart';

class AuthViewModel extends ChangeNotifier {
  final LoginUseCase loginUseCase;
  final RegisterUseCase registerUseCase;
  final LogoutUseCase logoutUseCase;
  final GetCurrentUserUseCase getCurrentUserUseCase;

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
  }) {
    _currentUser = getCurrentUserUseCase.execute();
    ready = _pulihkanSesi();
  }

  User get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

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
      _currentUser = await loginUseCase.execute(email, password);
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

  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _currentUser = await registerUseCase.execute(
        name: name,
        email: email,
        password: password,
      );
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
    _currentUser = getCurrentUserUseCase.execute();
    notifyListeners();
  }
}
