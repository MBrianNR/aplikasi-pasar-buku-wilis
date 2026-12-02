class ApiException implements Exception {
  final String message;
  const ApiException(this.message);
  @override
  String toString() => message;
}

/// Pengguna menutup/membatalkan pemilihan akun Google. Bukan error, jadi
/// UI tidak perlu menampilkan pesan kesalahan.
class LoginDibatalkanException extends ApiException {
  const LoginDibatalkanException() : super('Login dibatalkan.');
}
