import '../entities/user.dart';

abstract class AuthRepository {
  User getCurrentUser();
  Future<void> initialize();
  Future<User> loginWithEmail(String email, String password);
  Future<User> loginWithGoogle();
  Future<User> loginWithGoogleToken(String idToken);
  Stream<String> get googleWebTokens;
  Future<User> register({required String name, required String email, required String password});
  Future<User> uploadProfilePhoto(String filePath);
  Future<Map<String, dynamic>?> getMyStore();
  Future<Map<String, dynamic>> uploadStoreDocument(String filePath);
  Future<Map<String, dynamic>> submitStoreApplication(Map<String, dynamic> data);
  Future<void> logout();
}
