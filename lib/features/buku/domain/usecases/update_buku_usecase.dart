import '../entities/buku.dart';
import '../repositories/buku_repository.dart';

class UpdateBukuUseCase {
  final BukuRepository repository;
  UpdateBukuUseCase(this.repository);

  Future<Buku> execute(Buku buku) => repository.updateBuku(buku);
}
