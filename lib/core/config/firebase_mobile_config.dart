import 'package:firebase_core/firebase_core.dart';

/// Konfigurasi aplikasi Android pada Firebase Console (bukan service account).
/// Nilai ini dapat diisi dari google-services.json milik aplikasi Android.
class FirebaseMobileConfig {
  FirebaseMobileConfig._();

  static const apiKey = 'AIzaSyA0Qy5f0BS8iyyZvMg1mTaDzF6lcMG2u9Y';
  static const appId = '1:39615553448:android:28f8e397f76efe40bb079d';
  static const messagingSenderId = '39615553448';
  static const projectId = 'pasar-buku-wilis-50fe5';

  static bool get tersedia =>
      apiKey.isNotEmpty &&
      appId.isNotEmpty &&
      messagingSenderId.isNotEmpty &&
      projectId.isNotEmpty;

  static FirebaseOptions get android => FirebaseOptions(
        apiKey: apiKey,
        appId: appId,
        messagingSenderId: messagingSenderId,
        projectId: projectId,
      );
}
