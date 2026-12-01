import '../entities/penjual_chat.dart';
import '../entities/pesan_chat.dart';
import '../repositories/chat_repository.dart';

class TerimaBalasanUseCase {
  final ChatRepository repository;
  TerimaBalasanUseCase(this.repository);

  /// Balasan penjual (simulasi). Null bila percakapan sudah dihapus saat menunggu.
  Future<PesanChat?> execute(PenjualChat penjual, PesanChat pesanPengunjung) =>
      repository.ambilBalasan(penjual, pesanPengunjung);
}
