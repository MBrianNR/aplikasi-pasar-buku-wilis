/// Konfigurasi Google Sign-In. Client ID cukup diisi di SATU tempat ini.
///
/// Isi [webClientId] dengan OAuth Client ID bertipe **Web application** dari
/// Google Cloud Console (Google Auth Platform -> Clients). Bentuknya seperti:
/// `969949978423-xxxxxxxxxxxxxxxx.apps.googleusercontent.com`
///
/// Bisa juga ditimpa saat run tanpa mengubah file ini:
/// `flutter run -d chrome --web-port=5000 --dart-define=GOOGLE_SERVER_CLIENT_ID=...`
class GoogleConfig {
  GoogleConfig._();

  static const String webClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue: '969949978423-vbqrnrdknvt2lfslfsd7dj1cbjgdinr9.apps.googleusercontent.com',
  );

  static final RegExp _format = RegExp(r'^\d+-[a-z0-9_]+\.apps\.googleusercontent\.com$');

  /// `false` kalau Client ID masih placeholder, terpotong ("..."), atau salah format.
  static bool get isValid => _format.hasMatch(webClientId);
}
