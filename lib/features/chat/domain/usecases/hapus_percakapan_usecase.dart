import '../entities/penjual_chat.dart';
import '../repositories/chat_repository.dart';

class HapusPercakapanUseCase {
  final ChatRepository repository;
  HapusPercakapanUseCase(this.repository);

  void execute(PenjualChat penjual) => repository.hapusPercakapan(penjual);
}
