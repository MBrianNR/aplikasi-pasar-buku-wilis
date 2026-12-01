import '../../domain/entities/lampiran_foto.dart';
import '../../domain/entities/penjual_chat.dart';
import '../../domain/entities/pesan_chat.dart';
import '../../domain/entities/produk_chat.dart';
import '../../domain/repositories/chat_repository.dart';
import '../datasources/chat_local_datasource.dart';

class ChatRepositoryImpl implements ChatRepository {
  final ChatLocalDataSource localDataSource;

  ChatRepositoryImpl(this.localDataSource);

  @override
  List<PesanChat> getPesan(PenjualChat penjual) => localDataSource.getPesan(penjual);

  @override
  ProdukChat? getProduk(PenjualChat penjual) => localDataSource.getProduk(penjual);

  @override
  PesanChat kirimPesan(String kodeKios, String isi, List<LampiranFoto> foto) =>
      localDataSource.tambahPesanPengunjung(kodeKios, isi, foto);

  @override
  Future<PesanChat?> ambilBalasan(PenjualChat penjual, PesanChat pesanPengunjung) =>
      localDataSource.buatBalasan(penjual, pesanPengunjung);

  @override
  void hapusPercakapan(PenjualChat penjual) => localDataSource.hapusPercakapan(penjual);
}
