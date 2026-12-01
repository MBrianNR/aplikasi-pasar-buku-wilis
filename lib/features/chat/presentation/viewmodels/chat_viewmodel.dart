import 'package:flutter/foundation.dart';

import '../../domain/entities/lampiran_foto.dart';
import '../../domain/entities/penjual_chat.dart';
import '../../domain/entities/pesan_chat.dart';
import '../../domain/entities/produk_chat.dart';
import '../../domain/usecases/get_pesan_chat_usecase.dart';
import '../../domain/usecases/get_produk_chat_usecase.dart';
import '../../domain/usecases/hapus_percakapan_usecase.dart';
import '../../domain/usecases/kirim_pesan_usecase.dart';
import '../../domain/usecases/terima_balasan_usecase.dart';

/// Satu ViewModel untuk satu percakapan (satu kios). Dibuat setiap halaman chat
/// dibuka; riwayat pesannya sendiri tersimpan di data source, jadi tidak hilang
/// saat halaman ditutup.
class ChatViewModel extends ChangeNotifier {
  final PenjualChat penjual;
  final GetPesanChatUseCase getPesanChatUseCase;
  final GetProdukChatUseCase getProdukChatUseCase;
  final KirimPesanUseCase kirimPesanUseCase;
  final TerimaBalasanUseCase terimaBalasanUseCase;
  final HapusPercakapanUseCase hapusPercakapanUseCase;

  late List<PesanChat> _daftarPesan;
  ProdukChat? _produk;
  bool _penjualMengetik = false;
  bool _disposed = false;

  ChatViewModel({
    required this.penjual,
    required this.getPesanChatUseCase,
    required this.getProdukChatUseCase,
    required this.kirimPesanUseCase,
    required this.terimaBalasanUseCase,
    required this.hapusPercakapanUseCase,
    ProdukChat? produk,
  }) {
    _daftarPesan = List.of(getPesanChatUseCase.execute(penjual));
    _produk = produk ?? getProdukChatUseCase.execute(penjual);
  }

  List<PesanChat> get daftarPesan => _daftarPesan;
  ProdukChat? get produk => _produk;
  bool get penjualMengetik => _penjualMengetik;

  void _muatUlang() => _daftarPesan = List.of(getPesanChatUseCase.execute(penjual));

  /// Kirim pesan teks dan/atau foto, lalu tunggu balasan penjual.
  Future<void> kirim(String isi, {List<LampiranFoto> foto = const []}) async {
    final terkirim = kirimPesanUseCase.execute(
      kodeKios: penjual.kodeKios,
      isi: isi,
      foto: foto,
    );
    if (terkirim == null) return;

    _muatUlang();
    _penjualMengetik = true;
    notifyListeners();

    await terimaBalasanUseCase.execute(penjual, terkirim);

    _muatUlang();
    _penjualMengetik = false;
    notifyListeners();
  }

  void hapusPercakapan() {
    hapusPercakapanUseCase.execute(penjual);
    _muatUlang();
    _produk = null;
    _penjualMengetik = false;
    notifyListeners();
  }

  @override
  void notifyListeners() {
    if (_disposed) return;
    super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
