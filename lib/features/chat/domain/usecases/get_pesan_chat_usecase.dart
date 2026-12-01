import '../entities/penjual_chat.dart';
import '../entities/pesan_chat.dart';
import '../repositories/chat_repository.dart';

class GetPesanChatUseCase {
  final ChatRepository repository;
  GetPesanChatUseCase(this.repository);

  List<PesanChat> execute(PenjualChat penjual) => repository.getPesan(penjual);
}
