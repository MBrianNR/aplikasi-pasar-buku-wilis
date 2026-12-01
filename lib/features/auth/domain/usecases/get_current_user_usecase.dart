import '../entities/user.dart';
import '../repositories/auth_repository.dart';

class GetCurrentUserUseCase {
  final AuthRepository repository;
  GetCurrentUserUseCase(this.repository);

  User execute() => repository.getCurrentUser();
  Future<void> initialize() => repository.initialize();
}
