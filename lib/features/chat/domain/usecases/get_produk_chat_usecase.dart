import '../entities/penjual_chat.dart';
import '../entities/produk_chat.dart';
import '../repositories/chat_repository.dart';

class GetProdukChatUseCase {
  final ChatRepository repository;
  GetProdukChatUseCase(this.repository);

  ProdukChat? execute(PenjualChat penjual) => repository.getProduk(penjual);
}
