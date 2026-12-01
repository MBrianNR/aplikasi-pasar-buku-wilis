import '../entities/lampiran_foto.dart';
import '../entities/penjual_chat.dart';
import '../entities/pesan_chat.dart';
import '../entities/produk_chat.dart';

abstract class ChatRepository {
  List<PesanChat> getPesan(PenjualChat penjual);
  ProdukChat? getProduk(PenjualChat penjual);
  PesanChat kirimPesan(String kodeKios, String isi, List<LampiranFoto> foto);
  Future<PesanChat?> ambilBalasan(PenjualChat penjual, PesanChat pesanPengunjung);
  void hapusPercakapan(PenjualChat penjual);
}
