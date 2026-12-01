import '../entities/lampiran_foto.dart';
import '../entities/pesan_chat.dart';
import '../repositories/chat_repository.dart';

class KirimPesanUseCase {
  final ChatRepository repository;
  KirimPesanUseCase(this.repository);

  /// Mengembalikan null bila pesan kosong (tanpa teks dan tanpa foto).
  PesanChat? execute({
    required String kodeKios,
    required String isi,
    List<LampiranFoto> foto = const [],
  }) {
    final teks = isi.trim();
    if (teks.isEmpty && foto.isEmpty) return null;
    return repository.kirimPesan(kodeKios, teks, foto);
  }
}
