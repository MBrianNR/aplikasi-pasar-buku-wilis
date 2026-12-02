import '../entities/user.dart';
import '../repositories/auth_repository.dart';

class LoginGoogleUseCase {
  final AuthRepository repository;
  LoginGoogleUseCase(this.repository);

  /// Android/iOS: tampilkan pemilih akun Google lalu masuk.
  Future<User> execute() => repository.loginWithGoogle();

  /// Web: tukar ID token dari tombol Google dengan sesi aplikasi.
  Future<User> executeWithToken(String idToken) => repository.loginWithGoogleToken(idToken);

  /// Web: aliran ID token yang dihasilkan tombol Google.
  Stream<String> get webTokens => repository.googleWebTokens;
}
