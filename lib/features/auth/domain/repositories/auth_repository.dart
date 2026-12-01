import '../entities/user.dart';

abstract class AuthRepository {
  User getCurrentUser();
  Future<void> initialize();
  Future<User> loginWithEmail(String email, String password);
  Future<User> register({required String name, required String email, required String password});
  Future<User> uploadProfilePhoto(String filePath);
  Future<void> logout();
}
