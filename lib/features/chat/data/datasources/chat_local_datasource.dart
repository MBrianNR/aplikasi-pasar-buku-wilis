import '../../domain/entities/lampiran_foto.dart';
import '../../domain/entities/penjual_chat.dart';
import '../../domain/entities/pesan_chat.dart';
import '../../domain/entities/produk_chat.dart';

abstract class ChatLocalDataSource {
  List<PesanChat> getPesan(PenjualChat penjual);
  ProdukChat? getProduk(PenjualChat penjual);
  PesanChat tambahPesanPengunjung(String kodeKios, String isi, List<LampiranFoto> foto);
  Future<PesanChat?> buatBalasan(PenjualChat penjual, PesanChat pesanPengunjung);
  void hapusPercakapan(PenjualChat penjual);
}

/// Percakapan disimpan di memori: satu daftar pesan untuk setiap kios, sehingga
/// riwayat chat kios A-01 tidak bercampur dengan kios lain dan tetap ada selama
/// aplikasi berjalan. Balasan penjual adalah simulasi berbasis kata kunci.
class ChatLocalDataSourceImpl implements ChatLocalDataSource {
  static const _sapaan = 'Mas';
  static const _kiosContoh = 'A-04';

  final Duration jedaBalasan;
  final Map<String, List<PesanChat>> _percakapan = {};
  final Map<String, ProdukChat> _produk = {};
  int _urut = 0;

  ChatLocalDataSourceImpl({this.jedaBalasan = const Duration(milliseconds: 1400)});

  String _id() => 'pesan-${_urut++}';

  List<PesanChat> _ambil(PenjualChat penjual) =>
      _percakapan.putIfAbsent(penjual.kodeKios, () => _percakapanAwal(penjual));

  @override
  List<PesanChat> getPesan(PenjualChat penjual) => _ambil(penjual);

  @override
  ProdukChat? getProduk(PenjualChat penjual) {
    _ambil(penjual);
    return _produk[penjual.kodeKios];
  }

  @override
  PesanChat tambahPesanPengunjung(String kodeKios, String isi, List<LampiranFoto> foto) {
    final baru = PesanChat(
      id: _id(),
      isi: isi,
      dariPengunjung: true,
      waktu: DateTime.now(),
      foto: foto,
    );
    (_percakapan[kodeKios] ??= []).add(baru);
    return baru;
  }

  @override
  Future<PesanChat?> buatBalasan(PenjualChat penjual, PesanChat pesanPengunjung) async {
    await Future<void>.delayed(jedaBalasan);

    // Percakapan dihapus saat menunggu balasan: tidak ada yang dibalas lagi.
    final daftar = _percakapan[penjual.kodeKios];
    if (daftar == null || !daftar.contains(pesanPengunjung)) return null;

    for (final p in daftar) {
      if (p.dariPengunjung) p.status = StatusPesan.dibaca;
    }
    final balasan = _susunBalasan(penjual, pesanPengunjung);
    daftar.add(balasan);
    return balasan;
  }

  @override
  void hapusPercakapan(PenjualChat penjual) {
    _produk.remove(penjual.kodeKios);
    _percakapan[penjual.kodeKios] = [_sapaanAwal(penjual)];
  }

  // ---------- Isi percakapan ----------

  List<PesanChat> _percakapanAwal(PenjualChat penjual) {
    if (penjual.kodeKios == _kiosContoh) {
      _produk[penjual.kodeKios] = const ProdukChat(
        judul: 'Bumi Manusia (Edisi Pertama 1980)',
        harga: 'Rp 250.000',
        gambar: 'assets/images/buku_bumi_manusia.png',
      );
      return _percakapanBumiManusia();
    }
    return [_sapaanAwal(penjual)];
  }

  PesanChat _sapaanAwal(PenjualChat penjual) => PesanChat(
        id: _id(),
        dariPengunjung: false,
        waktu: DateTime.now(),
        isi: penjual.buka
            ? 'Halo $_sapaan, selamat datang di ${penjual.namaToko}. '
                'Ada buku yang sedang dicari? Silakan tanya, nanti saya bantu carikan.'
            : 'Halo $_sapaan, kios ${penjual.kodeKios} hari ini sedang tutup. '
                'Pesan $_sapaan tetap saya baca dan saya balas begitu kios buka.',
      );

  /// Contoh percakapan kios A-04 (Toko Barokah) sesuai desain.
  List<PesanChat> _percakapanBumiManusia() {
    final n = DateTime.now();
    DateTime jam(int h, int m) => DateTime(n.year, n.month, n.day, h, m);
    return [
      PesanChat(
        id: _id(),
        dariPengunjung: true,
        waktu: jam(14, 12),
        status: StatusPesan.dibaca,
        isi: 'Permisi Pak Ridwan, buku Bumi Manusia edisi Hasta Mitra 1980 ini masih ada di kios Blok A-04?',
      ),
      PesanChat(
        id: _id(),
        dariPengunjung: false,
        waktu: jam(14, 15),
        isi: 'Halo Mas, alhamdulillah masih ada di etalase tengah. Kondisi kertas menguning alami '
            'tapi jilid benang masih kokoh, halaman lengkap 535 lembar tanpa coretan.',
      ),
      PesanChat(
        id: _id(),
        dariPengunjung: false,
        waktu: jam(14, 16),
        isi: 'Ini foto detail punggung dan bagian dalamnya Mas. Asli terbitan pertama.',
        foto: const [
          LampiranFoto(aset: 'assets/images/chat_punggung_jilid.png', label: 'Punggung Jilid'),
          LampiranFoto(aset: 'assets/images/chat_halaman_satu.png', label: 'Hal. 1 & Redaksi'),
        ],
      ),
      PesanChat(
        id: _id(),
        dariPengunjung: true,
        waktu: jam(14, 19),
        status: StatusPesan.dibaca,
        isi: 'Bisa nego jadi Rp 220.000 Pak? Nanti sore saya mampir langsung ke kios setelah kuliah di UB.',
      ),
      PesanChat(
        id: _id(),
        dariPengunjung: false,
        waktu: jam(14, 22),
        isi: 'Bisa Mas, khusus mahasiswa monggo Rp 220.000 saya simpankan dulu di bawah meja '
            'biar tidak diambil pembeli lain ya. Ditunggu di kios sampai jam 6 sore.',
      ),
    ];
  }

  /// Balasan penjual berdasarkan kata kunci pada pesan pengunjung.
  PesanChat _susunBalasan(PenjualChat penjual, PesanChat tanya) {
    final q = tanya.isi.toLowerCase();
    bool memuat(List<String> kata) => kata.any(q.contains);

    String isi;
    List<LampiranFoto> foto = const [];

    if (!penjual.buka) {
      isi = 'Mohon maaf $_sapaan, kios ${penjual.kodeKios} sedang tutup hari ini. '
          'Pesannya saya catat, besok saya balas lebih lengkap ya.';
    } else if (tanya.adaFoto && q.isEmpty) {
      isi = 'Fotonya sudah saya terima, $_sapaan. Saya cek dulu di etalase ya, sebentar.';
    } else if (memuat(['foto', 'gambar'])) {
      if (penjual.kodeKios == _kiosContoh) {
        isi = 'Bisa $_sapaan, ini foto halaman depannya ya. Kalau perlu sudut lain, kabari saja.';
        foto = const [
          LampiranFoto(aset: 'assets/images/chat_halaman_satu.png', label: 'Hal. 1 & Redaksi'),
        ];
      } else {
        isi = 'Bisa $_sapaan, nanti saya foto dulu bagian depan dan dalamnya, mohon ditunggu sebentar ya.';
      }
    } else if (memuat(['jam', 'buka', 'tutup'])) {
      isi = 'Kios ${penjual.kodeKios} buka sampai jam ${penjual.tutup} WIB, $_sapaan. '
          'Mampir saja sebelum itu ya.';
    } else if (memuat(['nego', 'tawar', 'kurang', 'diskon', 'murah'])) {
      isi = 'Boleh $_sapaan, harganya bisa dibicarakan. Nanti kita sesuaikan dengan kondisi '
          'bukunya waktu $_sapaan mampir ke kios.';
    } else if (memuat(['harga', 'berapa'])) {
      isi = 'Untuk harga, $_sapaan bisa lihat di kartu buku di atas. '
          'Kalau cocok, nanti kita bicarakan lagi di kios.';
    } else if (memuat(['stok', 'ada', 'tersedia', 'ready', 'masih'])) {
      isi = 'Coba sebutkan judul lengkap atau nama penulisnya $_sapaan, '
          'nanti saya cek di etalase dan rak belakang.';
    } else if (memuat(['terima kasih', 'makasih', 'thanks'])) {
      isi = 'Sama-sama $_sapaan. Ditunggu kedatangannya di kios ${penjual.kodeKios} ya.';
    } else if (memuat(['lokasi', 'dimana', 'di mana', 'denah', 'alamat'])) {
      isi = 'Kios kami di Blok ${penjual.kodeKios}, $_sapaan. Posisinya bisa dilihat di menu Denah.';
    } else {
      isi = 'Baik $_sapaan, pesannya sudah saya terima. '
          'Silakan mampir ke kios ${penjual.kodeKios}, nanti saya bantu carikan.';
    }

    return PesanChat(
      id: _id(),
      isi: isi,
      dariPengunjung: false,
      waktu: DateTime.now(),
      foto: foto,
    );
  }
}
