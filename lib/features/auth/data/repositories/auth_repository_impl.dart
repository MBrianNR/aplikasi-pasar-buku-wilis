import '../../domain/entities/user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_datasource.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource remoteDataSource;

  AuthRepositoryImpl(this.remoteDataSource);

  @override
  User getCurrentUser() => remoteDataSource.currentUser ?? User.guest;

  @override
  Future<void> initialize() => remoteDataSource.initialize();

  @override
  Future<User> loginWithEmail(String email, String password) async =>
      remoteDataSource.loginWithEmail(email, password);

  @override
  Future<User> loginWithGoogle() => remoteDataSource.loginWithGoogle();

  @override
  Future<User> loginWithGoogleToken(String idToken) => remoteDataSource.loginWithGoogleToken(idToken);

  @override
  Stream<String> get googleWebTokens => remoteDataSource.googleWebTokens;

  @override
  Future<User> register({
    required String name,
    required String email,
    required String password,
  }) async =>
      remoteDataSource.register(name, email, password);

  @override
  Future<User> uploadProfilePhoto(String filePath) => remoteDataSource.uploadProfilePhoto(filePath);

  @override
  Future<Map<String, dynamic>?> getMyStore() => remoteDataSource.getMyStore();

  @override
  Future<Map<String, dynamic>> uploadStoreDocument(String filePath) => remoteDataSource.uploadStoreDocument(filePath);

  @override
  Future<Map<String, dynamic>> submitStoreApplication(Map<String, dynamic> data) => remoteDataSource.submitStoreApplication(data);

  @override
  Future<void> logout() async => remoteDataSource.logout();
}
