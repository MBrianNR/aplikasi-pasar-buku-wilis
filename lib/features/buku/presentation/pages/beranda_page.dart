import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../main_shell/presentation/pages/main_shell.dart';
import '../../../kios/domain/entities/kios.dart';
import '../../../kios/presentation/viewmodels/denah_viewmodel.dart';
import '../../domain/entities/buku.dart';
import '../../domain/entities/buku_temuan.dart';
import '../../domain/entities/kategori.dart';
import '../../domain/usecases/get_buku_temuan_usecase.dart';
import '../../domain/usecases/get_kategori_tematik_usecase.dart';
import '../viewmodels/stok_kategori_viewmodel.dart';
import '../widgets/buku_cover.dart';
import 'kategori_detail_page.dart';
import 'detail_buku_page.dart';

/// Beranda: sambutan, kategori pilihan, pencarian, dan temuan istimewa hari ini.
class BerandaPage extends StatefulWidget {
  final ValueChanged<int> onNavigate;
  const BerandaPage({super.key, required this.onNavigate});
  @override
  State<BerandaPage> createState() => _BerandaPageState();
}

class _BerandaPageState extends State<BerandaPage> {
  final _cari = TextEditingController();
  late final StokKategoriViewModel _stokVm;
  late final DenahViewModel _denahVm;
  Timer? _timerStatusKios;
  late final List<KategoriTematik> _kategoriPilihanList;
  late final List<BukuTemuan> _bukuTemuanList;

  @override
  void initState() {
    super.initState();
    _stokVm = Injection.get<StokKategoriViewModel>();
    _denahVm = Injection.get<DenahViewModel>();
    _kategoriPilihanList = Injection.get<GetKategoriTematikUseCase>().execute();
    _bukuTemuanList = Injection.get<GetBukuTemuanUseCase>().execute();
    _stokVm.mulaiPantau();
    _timerStatusKios = Timer.periodic(
      const Duration(seconds: 30),
      (_) => unawaited(_denahVm.refreshKios()),
    );
  }

  @override
  void dispose() {
    _cari.dispose();
    _stokVm.berhenti();
    _timerStatusKios?.cancel();
    super.dispose();
  }

  int get _jumlahKiosBukaHariIni => _denahVm.daftarKios
      .where((Kios kios) =>
          kios.statusOperasional == 'buka' &&
          !kios.tersedia &&
          !kios.menungguVerifikasi)
      .length;

  int _jumlahJudulKategori(KategoriTematik kategori) =>
      _stokVm.bukuUntuk(kategori.kategoriApi).length;

  KategoriTematik? get _kategoriPalingBanyak {
    if (!_stokVm.termuat) return null;
    final kategoriBerisi = _kategoriPilihanList
        .where((kategori) => _jumlahJudulKategori(kategori) > 0)
        .toList()
      ..sort((a, b) =>
          _jumlahJudulKategori(b).compareTo(_jumlahJudulKategori(a)));
    return kategoriBerisi.isEmpty ? null : kategoriBerisi.first;
  }

  List<BukuTemuan> get _hasil {
    final q = _cari.text.trim().toLowerCase();
    final bukuApi = _stokVm.buku;
    final sumber = _stokVm.termuat && bukuApi.isNotEmpty
        ? bukuApi.map(_ubahKeBukuTemuan).toList()
        : _bukuTemuanList;
    if (q.isEmpty) return sumber;
    return sumber
        .where((b) =>
            b.judul.toLowerCase().contains(q) ||
            b.penulis.toLowerCase().contains(q))
        .toList();
  }

  BukuTemuan _ubahKeBukuTemuan(Buku buku) {
    final gambar = switch (buku.kategori.toLowerCase()) {
      'pelajaran' => 'assets/images/kategori_1.png',
      'kuliah' => 'assets/images/kategori_3.png',
      'kamus' => 'assets/images/kategori_4.png',
      'komik' => 'assets/images/kategori_5.png',
      'agama' => 'assets/images/kategori_6.png',
      'majalah' => 'assets/images/kategori_7.png',
      _ => 'assets/images/kategori_8.png',
    };
    final namaToko = buku.pemasok.trim().isEmpty ? 'Tidak dicantumkan' : buku.pemasok;
    final kios = buku.kiosId?.trim().isNotEmpty == true
        ? buku.kiosId!
        : 'Tidak dicantumkan';
    final galeri = [
      if (buku.coverUrl?.trim().isNotEmpty == true) buku.coverUrl!,
      ...buku.fotoTambahanUrls,
    ];
    return BukuTemuan(
      gambar: gambar,
      gambarUrl: buku.coverUrl,
      galeri: galeri,
      info: '${buku.jumlah} eksemplar tersedia',
      stokTersedia: buku.jumlah > 0 ? '${formatRibuan(buku.jumlah)} Buku' : 'Stok habis',
      judul: buku.judul,
      penulis: buku.penulis,
      harga: buku.harga > 0 ? 'Rp ${formatRibuan(buku.harga)}' : 'Tanyakan harga di kios',
      kios: kios,
      kategori: buku.kategori,
      penerbit: buku.penerbit?.trim().isNotEmpty == true ? buku.penerbit! : 'Tidak dicantumkan',
      tahunTerbit: buku.tahunTerbit?.trim().isNotEmpty == true ? buku.tahunTerbit! : 'Tidak dicantumkan',
      jumlahHalaman: buku.jumlahHalaman == null ? 'Tidak dicantumkan' : '${buku.jumlahHalaman} halaman',
      kondisi: buku.kondisiFisik?.trim().isNotEmpty == true ? buku.kondisiFisik! : 'Tidak dicantumkan',
      jumlahTerjual: 'Tidak dicantumkan',
      namaToko: namaToko,
      pemilikToko: 'Tidak dicantumkan',
      lokasiToko: kios == 'Tidak dicantumkan' ? kios : 'Kios Blok $kios',
      jamBuka: 'Tidak dicantumkan',
      ringkasan: buku.deskripsi?.trim().isNotEmpty == true ? buku.deskripsi! : 'Tidak dicantumkan',
    );
  }

  void _bukaDetailBuku(BukuTemuan buku) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => DetailBukuPage(
        buku: buku,
        rekomendasi:
            _hasil.where((item) => item.judul != buku.judul).toList(),
      ),
    ));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _stokVm,
        builder: (context, _) => ListenableBuilder(
          listenable: _denahVm,
          builder: (context, _) => _isi(),
        ),
      );

  Widget _isi() {
    final bawahAman = 110 + MediaQuery.paddingOf(context).bottom;
    return Column(children: [
      const WilisHeader(
          title: 'Pasar Buku Wilis',
          subtitle: 'MALANG • SEJAK 1980-AN',
          titleSize: 18),
      Expanded(
        child: ListView(
          padding: EdgeInsets.fromLTRB(16, 16, 16, bawahAman),
          children: [
            _hero(),
            const SizedBox(height: 16),
            _pencarian(),
            const SizedBox(height: 24),
            _judulKategori(),
            const SizedBox(height: 12),
            _kategoriUnggulan(),
            const SizedBox(height: 28),
            Text('Temuan Istimewa Hari Ini',
                style: sans(18, weight: FontWeight.w800, color: AppColors.ink)),
            const SizedBox(height: 2),
            Text('Kurasi langsung dari tumpukan kios Wilis',
                style: sans(12.5, color: AppColors.muted)),
            const SizedBox(height: 14),
            _temuan(),
          ],
        ),
      ),
    ]);
  }

  Widget _hero() => Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: Colors.white.withValues(alpha: 0.92), width: 1.4),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFD6EEFC), Color(0xFFEDF6FE), Color(0xFFFFFFFF)],
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x140284C7),
              blurRadius: 24,
              offset: Offset(0, 10),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(children: [
          Positioned(
            right: -28,
            top: -28,
            child: Container(
              width: 130,
              height: 130,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [
                  AppColors.sky400.withValues(alpha: 0.24),
                  AppColors.sky400.withValues(alpha: 0.0),
                ]),
              ),
            ),
          ),
          Positioned(
            left: -20,
            bottom: -36,
            child: Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [
                  AppColors.primary.withValues(alpha: 0.14),
                  AppColors.primary.withValues(alpha: 0.0),
                ]),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Pill(
                'Cagar Literasi Malang',
                icon: Icons.verified_rounded,
                background: Colors.white.withValues(alpha: 0.78),
                foreground: AppColors.primaryDark,
                borderColor: Colors.white.withValues(alpha: 0.95),
                fontSize: 12,
                weight: FontWeight.w700,
                letterSpacing: 0,
              ),
              const SizedBox(height: 14),
              Text('Temukan Harta Karun\nPustaka Nusantara',
                  style: serif(25, height: 1.22)),
              const SizedBox(height: 10),
              Text(
                'Lebih dari 60 kios buku antik, literatur langka, dan buku teks tersambung langsung dengan penjual Wilis.',
                style: sans(13.5, color: AppColors.body, height: 1.5),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.9)),
                ),
                child: Row(children: [
                  Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: _denahVm.kiosTersinkron
                          ? const Color(0xFF10B981)
                          : AppColors.slate200,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      _denahVm.kiosTersinkron
                          ? '$_jumlahKiosBukaHariIni Kios Buka Hari Ini'
                          : _denahVm.kiosGagalDimuat
                              ? 'Data kios belum tersedia'
                              : 'Memuat status kios...',
                      style: sans(12.5, weight: FontWeight.w700, color: AppColors.ink),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      _denahVm.kiosGagalDimuat && _denahVm.kiosTersinkron
                          ? 'Data terakhir; gagal menyinkronkan'
                          : 'Diperbarui otomatis',
                      textAlign: TextAlign.right,
                      style: sans(10.5, color: AppColors.muted),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                  ),
                ]),
              ),
            ]),
          ),
        ]),
      );

  Widget _pencarian() => Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0D0284C7),
              blurRadius: 16,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: TextField(
          controller: _cari,
          onChanged: (_) => setState(() {}),
          style: sans(14, color: AppColors.ink),
          decoration: InputDecoration(
            hintText: 'Cari judul, pengarang, komik, atau kaset...',
            hintStyle: sans(13.5, color: const Color(0xFF94A3B8)),
            prefixIcon: const Padding(
              padding: EdgeInsets.only(left: 8),
              child: Icon(Icons.search_rounded, color: AppColors.primary),
            ),
            filled: true,
            fillColor: AppColors.surfaceCard,
            contentPadding: const EdgeInsets.symmetric(vertical: 15, horizontal: 18),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(999),
              borderSide: const BorderSide(color: AppColors.outlineSoft),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(999),
              borderSide: const BorderSide(color: AppColors.outlineSoft),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(999),
              borderSide: const BorderSide(color: AppColors.primary, width: 1.6),
            ),
          ),
        ),
      );

  Widget _judulKategori() => Row(children: [
        Expanded(
          child: Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.end,
            children: [
              Text(
                'Kategori Pilihan',
                style: sans(18, weight: FontWeight.w800, color: AppColors.ink),
              ),
              Text(
                '${_kategoriPilihanList.length} Kategori Buku',
                style: sans(12.5, color: AppColors.muted),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Material(
          color: AppColors.surfaceContainer,
          borderRadius: BorderRadius.circular(999),
          child: InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: () => widget.onNavigate(NavTab.kategori),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Text(
                'Lihat Semua ›',
                style: sans(12, weight: FontWeight.w700, color: AppColors.primaryDark),
              ),
            ),
          ),
        ),
      ]);

  Widget _kategoriUnggulan() {
    final kategori = _kategoriPalingBanyak;
    final jumlahJudul = kategori == null ? 0 : _jumlahJudulKategori(kategori);
    final nama = kategori?.nama ??
        (_stokVm.termuat ? 'Belum ada buku' : 'Memuat kategori...');
    final deskripsi = kategori?.deskripsi ??
        (_stokVm.termuat
            ? 'Kategori akan tampil di sini setelah buku tersedia di katalog.'
            : 'Mengambil jumlah buku dari katalog...');
    final jumlah = !_stokVm.termuat
        ? 'Memuat...'
        : '$jumlahJudul Buku Tersedia';

    return Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(26),
        child: InkWell(
          borderRadius: BorderRadius.circular(26),
          onTap: () {
            if (kategori == null) {
              widget.onNavigate(NavTab.kategori);
              return;
            }
            Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => KategoriDetailPage(kategori: kategori),
            ));
          },
          child: SoftCard(
            radius: 26,
            color: AppColors.surfaceCard,
            borderColor: AppColors.sky200.withValues(alpha: 0.75),
            padding: const EdgeInsets.all(18),
            child: Row(children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Pill(
                      kategori == null ? 'KATEGORI PILIHAN' : 'PALING BANYAK BUKU',
                      background: AppColors.surfaceContainerHigh,
                      foreground: AppColors.primaryDark,
                      borderColor: Colors.white.withValues(alpha: 0.9),
                      fontSize: 10,
                      letterSpacing: 0.6,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      nama,
                      style: sans(18, weight: FontWeight.w800, color: AppColors.ink),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      deskripsi,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: sans(12.5, color: AppColors.muted),
                    ),
                    const SizedBox(height: 10),
                    Row(mainAxisSize: MainAxisSize.min, children: [
                      Text(
                        jumlah,
                        style: sans(13, weight: FontWeight.w700, color: AppColors.primary),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.arrow_forward_rounded, size: 15, color: AppColors.primary),
                    ]),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.surfaceContainerHigh, Colors.white],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.9), width: 1.3),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x140284C7),
                      blurRadius: 12,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.menu_book_rounded,
                  color: AppColors.primaryDark,
                  size: 26,
                ),
              ),
            ]),
          ),
        ),
      );
  }

  Widget _temuan() {
    final data = _hasil;
    if (data.isEmpty) {
      return SoftCard(
        child: Text(
          'Belum ada temuan untuk "${_cari.text.trim()}". Coba kata kunci lain atau tanya di Forum.',
          style: sans(13, color: AppColors.body),
        ),
      );
    }
    final lebarKartu = (MediaQuery.sizeOf(context).width - 50) / 2;
    return SizedBox(
      height: 278,
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (var i = 0; i < data.length; i++) ...[
              if (i > 0) const SizedBox(width: 12),
              SizedBox(width: lebarKartu, child: _kartuBuku(data[i])),
            ],
          ]),
        ),
      ),
    );
  }

  Widget _kartuBuku(BukuTemuan b) => Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0A0284C7),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: AppColors.surfaceCard,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: const BorderSide(color: AppColors.outlineSoft),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => _bukaDetailBuku(b),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(
                width: double.infinity,
                height: 148,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(7, 7, 7, 0),
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppColors.surfaceLow,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          padding: const EdgeInsets.all(6),
                          child: Center(
                            child: AspectRatio(
                              aspectRatio: 3 / 4,
                              child: BukuCover(
                                source: b.gambarUrl ?? b.gambar,
                                fallbackAsset: b.gambar,
                                fit: BoxFit.contain,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 10,
                      right: 10,
                      child: WishlistHeartButton(buku: b),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Pill(
                          b.kategori.isEmpty ? 'Koleksi Buku' : b.kategori,
                          fontSize: 9,
                          letterSpacing: 0,
                          weight: FontWeight.w600,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          b.judul,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: sans(12.5,
                              weight: FontWeight.w700,
                              color: AppColors.ink,
                              height: 1.15),
                        ),
                        const SizedBox(height: 2),
                        Text(b.penulis,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: sans(10.5, color: AppColors.muted)),
                        const SizedBox(height: 5),
                        Text(
                          b.harga,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: sans(12.5,
                              weight: FontWeight.w800,
                              color: AppColors.primary),
                        ),
                        const SizedBox(height: 2),
                        Row(children: [
                          Icon(
                            Icons.circle,
                            size: 6,
                            color: b.stokTersedia.toLowerCase().contains('habis')
                                ? Colors.deepOrange
                                : AppColors.green,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              b.stokTersedia == 'Stok habis'
                                  ? b.stokTersedia
                                  : 'Stok: ${b.stokTersedia}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: sans(
                                9,
                                color: b.stokTersedia.toLowerCase().contains('habis')
                                    ? Colors.deepOrange
                                    : AppColors.green,
                              ),
                            ),
                          ),
                        ]),
                      ]),
                ),
              ),
            ]),
          ),
        ),
      );
}
