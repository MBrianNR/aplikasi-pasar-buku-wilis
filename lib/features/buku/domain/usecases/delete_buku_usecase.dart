import '../repositories/buku_repository.dart';

class DeleteBukuUseCase {
  final BukuRepository repository;
  DeleteBukuUseCase(this.repository);

  Future<void> execute(int id) => repository.deleteBuku(id);
}
