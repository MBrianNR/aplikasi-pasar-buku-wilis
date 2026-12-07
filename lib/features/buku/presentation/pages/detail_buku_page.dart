import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../domain/entities/buku.dart';
import '../../../chat/domain/entities/produk_chat.dart';
import '../../../chat/presentation/pages/chat_kios_page.dart';
import '../../../kios/domain/entities/kios.dart';
import '../../../kios/domain/usecases/get_daftar_kios_usecase.dart';
import '../../domain/entities/buku_temuan.dart';
import 'toko_saya_page.dart';
import '../viewmodels/koleksi_pribadi_viewmodel.dart';
import '../../domain/usecases/get_buku_list_usecase.dart';
import '../widgets/buku_cover.dart';

class DetailBukuPage extends StatefulWidget {
  final BukuTemuan buku;
  final List<BukuTemuan> rekomendasi;

  const DetailBukuPage({
    super.key,
    required this.buku,
    this.rekomendasi = const [],
  });

  @override
  State<DetailBukuPage> createState() => _DetailBukuPageState();
}

class _DetailBukuPageState extends State<DetailBukuPage> {
  late final KoleksiPribadiViewModel? _koleksi =
      Injection.tryGet<KoleksiPribadiViewModel>();
  final GlobalKey _wishlistBtnKey = GlobalKey();
  final GlobalKey _simpanBtnKey = GlobalKey();
  bool _disimpanLokal = false;
  bool _wishlistLokal = false;
  int _fotoTerpilih = 0;
  String? _fotoTokoUrl;
  Kios? _kiosToko; // data kios dari backend (jam buka/tutup + status saat ini)
  late List<BukuTemuan> _rekomendasi;

  @override
  void initState() {
    super.initState();
    _fotoTokoUrl = widget.buku.fotoTokoUrl;
    _rekomendasi = widget.rekomendasi;
    _muatRekomendasi();
    _muatInfoToko();
  }

  Future<void> _muatRekomendasi() async {
    try {
      final daftar = await Injection.get<GetBukuListUseCase>().execute();
      final kategori = widget.buku.kategori.trim().toLowerCase();
      final terkait = daftar
          .where((buku) =>
              buku.judul.trim().toLowerCase() !=
                  widget.buku.judul.trim().toLowerCase() &&
              buku.kategori.trim().toLowerCase() == kategori)
          .map(_ubahKeBukuTemuan)
          .toList();
      if (mounted) {
        setState(() => _rekomendasi = terkait);
      }
    } catch (_) {
      // Gunakan rekomendasi dari halaman sebelumnya jika katalog gagal dimuat.
    }
  }

  BukuTemuan _ubahKeBukuTemuan(Buku buku) {
    final kios = buku.kiosId?.trim() ?? '';
    final fallback = switch (buku.kategori.toLowerCase()) {
      'kuliah' || 'teknik' => 'assets/images/kategori_3.png',
      'kamus' || 'bahasa' => 'assets/images/kategori_4.png',
      'komik' => 'assets/images/kategori_5.png',
      'agama' => 'assets/images/kategori_6.png',
      'majalah' => 'assets/images/kategori_7.png',
      'novel' || 'sastra' => 'assets/images/cover_bumi.png',
      _ => 'assets/images/kategori_8.png',
    };
    return BukuTemuan(
      gambar: fallback,
      gambarUrl: buku.coverUrl,
      galeri: [
        if (buku.coverUrl?.trim().isNotEmpty == true) buku.coverUrl!,
        ...buku.fotoTambahanUrls,
      ],
      info: buku.jumlah > 0 ? 'Stok ${buku.jumlah} tersedia' : 'Stok habis',
      stokTersedia: buku.jumlah > 0
          ? '${formatRibuan(buku.jumlah)} Buku'
          : 'Stok habis',
      judul: buku.judul,
      penulis: buku.penulis,
      harga: buku.harga > 0
          ? 'Rp ${formatRibuan(buku.harga)}'
          : 'Tanyakan harga di kios',
      kios: kios,
      kategori: buku.kategori,
      penerbit: buku.penerbit ?? 'Tidak dicantumkan',
      tahunTerbit: buku.tahunTerbit ?? 'Tidak dicantumkan',
      jumlahHalaman: buku.jumlahHalaman == null
          ? 'Tidak dicantumkan'
          : '${buku.jumlahHalaman} halaman',
      kondisi: buku.kondisiFisik ?? 'Tidak dicantumkan',
      namaToko: buku.pemasok,
      pemilikToko: '',
      lokasiToko: kios.isEmpty ? '' : 'Kios $kios',
      jamBuka: 'Tidak dicantumkan',
      ringkasan: buku.deskripsi ?? 'Tidak dicantumkan',
    );
  }

  /// Ambil foto, jam buka/tutup, dan status buka/tutup toko dari backend.
  Future<void> _muatInfoToko() async {
    final kode = _kodeKios;
    if (kode.isEmpty) return;
    try {
      final daftar = await Injection.get<GetDaftarKiosUseCase>().refresh();
      for (final kios in daftar) {
        if (kios.kode.toUpperCase() == kode.toUpperCase()) {
          if (!mounted) return;
          setState(() {
            _kiosToko = kios;
            if (_fotoTokoUrl?.trim().isNotEmpty != true &&
                kios.avatar?.trim().isNotEmpty == true) {
              _fotoTokoUrl = kios.avatar;
            }
          });
          return;
        }
      }
    } catch (_) {
      // Detail buku tetap dapat dibuka meski info toko gagal dimuat.
    }
  }

  /// Status toko: data terbaru dari backend, atau status yang dibawa dari halaman
  /// sebelumnya (mis. Profil Toko) supaya tampilannya sama sejak awal dibuka.
  String? get _statusToko => _kiosToko?.statusOperasional ?? widget.buku.statusToko;

  /// Ambil rentang jam saja ("08.30 - 17.00") dari teks jam operasional,
  /// sehingga akhiran "WIB" tidak tertulis dua kali.
  String? get _rentangJamToko {
    final dariBackend = _kiosToko?.rentangJam;
    if (dariBackend != null) return dariBackend;
    final teks = widget.buku.jamBuka.trim();
    if (_display(teks) == 'Tidak dicantumkan') return null;
    final cocok = RegExp(r'(\d{1,2})[.:](\d{2})\s*[-–—]\s*(\d{1,2})[.:](\d{2})')
        .firstMatch(teks);
    if (cocok != null) {
      return '${cocok[1]}.${cocok[2]} - ${cocok[3]}.${cocok[4]}';
    }
    final tanpaWib = teks.replaceAll(RegExp(r'\s*WIB\s*', caseSensitive: false), ' ').trim();
    return tanpaWib.isEmpty ? null : tanpaWib;
  }

  String get _teksJamToko {
    final rentang = _rentangJamToko;
    final status = _statusToko;
    if (rentang == null) {
      return switch (status) {
        'tutup' => 'Tutup',
        'tutup_sementara' => 'Tutup sementara',
        'di_luar_jam' => 'Sedang tutup',
        _ => 'Jam operasional: Tidak dicantumkan',
      };
    }
    return switch (status) {
      'tutup' => 'Tutup (jam operasional $rentang WIB)',
      'tutup_sementara' => 'Tutup sementara (jam operasional $rentang WIB)',
      'di_luar_jam' => _kiosToko?.jamBukaTampil != null
          ? 'Sedang tutup, buka pukul ${_kiosToko!.jamBukaTampil} WIB'
          : 'Sedang tutup (jam operasional $rentang WIB)',
      _ => 'Buka hari ini ($rentang WIB)',
    };
  }

  /// Hijau kalau toko buka, merah kalau tutup / tutup sementara.
  Color get _warnaJamToko {
    final status = _statusToko;
    if (status == null) return AppColors.green;
    return status == 'buka' ? AppColors.green : const Color(0xFFB91C1C);
  }

  String get _kodeKios {
    String normalisasi(String value) => value
        .replaceFirst(RegExp(r'^Kios(?:\s+Blok)?\s*', caseSensitive: false), '')
        .trim();

    final kode = normalisasi(widget.buku.kios.trim());
    if (kode.isNotEmpty &&
        !kode.toLowerCase().contains('tidak dicantumkan')) {
      return kode;
    }
    final lokasi = normalisasi(widget.buku.lokasiToko.trim());
    return lokasi.toLowerCase().contains('tidak dicantumkan') ? '' : lokasi;
  }

  String get _labelKios => _kodeKios.isEmpty ? '' : 'Kios $_kodeKios';

  bool get _disimpan =>
      _koleksi?.isBukuTersimpan(widget.buku) ?? _disimpanLokal;

  bool get _diWishlist =>
      _koleksi?.isWishlist(widget.buku) ?? _wishlistLokal;

  void _toggleSimpan() {
    final koleksi = _koleksi;
    final nowSaved = koleksi != null
        ? koleksi.toggleBukuTersimpan(widget.buku)
        : (_disimpanLokal = !_disimpanLokal);
    setState(() {});
    pesan(
      context,
      nowSaved
          ? '"${widget.buku.judul}" disimpan ke Daftar Tersimpan.'
          : '"${widget.buku.judul}" dihapus dari Daftar Tersimpan.',
      targetKey: _simpanBtnKey,
    );
  }

  void _toggleWishlist() {
    final koleksi = _koleksi;
    final nowAdded = koleksi != null
        ? koleksi.toggleWishlist(widget.buku)
        : (_wishlistLokal = !_wishlistLokal);
    setState(() {});
    pesan(
      context,
      nowAdded
          ? '"${widget.buku.judul}" ditambahkan ke Wishlist.'
          : '"${widget.buku.judul}" dihapus dari Wishlist.',
      targetKey: _wishlistBtnKey,
    );
  }

  List<String> get _galeri =>
      widget.buku.galeri.isEmpty
          ? [widget.buku.gambarUrl ?? widget.buku.gambar]
          : widget.buku.galeri;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.pageSoft,
      appBar: AppBar(
        backgroundColor: AppColors.glassFill,
        foregroundColor: AppColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        title: Text('Detail Buku', style: serif(19)),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: [
                _buildGaleri(),
                const SizedBox(height: 16),
                _buildInformasiBuku(),
                const SizedBox(height: 16),
                _buildToko(),
                const SizedBox(height: 16),
                _buildRingkasan(),
                const SizedBox(height: 16),
                _buildSpesifikasi(),
                if (_rekomendasi.isNotEmpty) ...[
                  const SizedBox(height: 28),
                  _buildRekomendasi(),
                ],
              ],
            ),
          ),
          ClipRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.86),
                  border: Border(
                    top: BorderSide(color: AppColors.outlineSoft.withValues(alpha: 0.9)),
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x0D0284C7),
                      blurRadius: 16,
                      offset: Offset(0, -4),
                    ),
                  ],
                ),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                    child: Row(
                      children: [
                        SizedBox(
                          key: _wishlistBtnKey,
                          width: 48,
                          height: 48,
                          child: OutlinedButton(
                            onPressed: _toggleWishlist,
                            style: OutlinedButton.styleFrom(
                              padding: EdgeInsets.zero,
                              backgroundColor: _diWishlist
                                  ? const Color(0xFFFFE4E6)
                                  : AppColors.surfaceContainer,
                              side: BorderSide(
                                color: _diWishlist ? AppColors.like : AppColors.outlineSoft,
                              ),
                              shape: const CircleBorder(),
                            ),
                            child: Icon(
                              _diWishlist ? Icons.favorite : Icons.favorite_border,
                              color: _diWishlist ? AppColors.like : AppColors.ink,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          key: _simpanBtnKey,
                          width: 48,
                          height: 48,
                          child: OutlinedButton(
                            onPressed: _toggleSimpan,
                            style: OutlinedButton.styleFrom(
                              padding: EdgeInsets.zero,
                              backgroundColor: _disimpan
                                  ? AppColors.sky100
                                  : AppColors.surfaceContainer,
                              side: BorderSide(
                                color: _disimpan ? AppColors.primary : AppColors.outlineSoft,
                              ),
                              shape: const CircleBorder(),
                            ),
                            child: Icon(
                              _disimpan ? Icons.bookmark : Icons.bookmark_border,
                              color: _disimpan ? AppColors.primary : AppColors.ink,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: _chatPenjual,
                            icon: const Icon(Icons.chat_outlined),
                            label: const Text('Chat Penjual'),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              minimumSize: const Size.fromHeight(48),
                              shape: const StadiumBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGaleri() {
    final photos = _galeri;
    return _card(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              height: 250,
              width: double.infinity,
              color: AppColors.sky50,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: BukuCover(
                      source: photos[_fotoTerpilih],
                      fallbackAsset: widget.buku.gambar,
                      fit: BoxFit.contain,
                    ),
                  ),
                  Positioned(
                    right: 10,
                    bottom: 10,
                    child:
                        _badge('${_fotoTerpilih + 1} / ${photos.length} Foto'),
                  ),
                ],
              ),
            ),
          ),
          if (photos.length > 1) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 62,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: photos.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) => GestureDetector(
                  onTap: () => setState(() => _fotoTerpilih = index),
                  child: Container(
                    width: 62,
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(
                        color: index == _fotoTerpilih
                            ? AppColors.primary
                            : AppColors.slate200,
                        width: index == _fotoTerpilih ? 2 : 1,
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: BukuCover(
                        source: photos[index],
                        fallbackAsset: widget.buku.gambar,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInformasiBuku() {
    final buku = widget.buku;
    return _card(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(buku.kategori.toUpperCase(),
              style:
                  sans(11, weight: FontWeight.w800, color: AppColors.primary)),
          const SizedBox(height: 5),
          Text(buku.judul,
              style: serif(19, weight: FontWeight.w700, height: 1.25)),
          const SizedBox(height: 4),
          Text(buku.penulis, style: sans(13, color: AppColors.body)),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.circle, size: 8, color: AppColors.primary),
              const SizedBox(width: 7),
              Text('Stok ${buku.stokTersedia}',
                  style: sans(12, weight: FontWeight.w600, color: AppColors.primary)),
            ],
          ),
          const Divider(height: 22),
          Text('Harga Pasar Kios Wilis',
              style: sans(11.5, color: AppColors.body)),
          const SizedBox(height: 2),
          Text(buku.harga,
              style:
                  sans(23, weight: FontWeight.w800, color: AppColors.primary)),
        ],
      ),
    );
  }

  Widget _buildToko() {
    final buku = widget.buku;
    return _card(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ClipOval(
                child: SizedBox(
                  width: 52,
                  height: 52,
                  child: _fotoTokoUrl?.trim().isNotEmpty == true
                      ? Image.network(
                          _fotoTokoUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => _avatarTokoFallback(),
                        )
                      : _avatarTokoFallback(),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(buku.namaToko,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: sans(14, weight: FontWeight.w700)),
                        ),
                        const SizedBox(width: 4),
                        const Icon(Icons.verified,
                            size: 16, color: AppColors.primary),
                      ],
                    ),
                    if (_labelKios.isNotEmpty)
                      Text(_labelKios,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: sans(11.5, color: AppColors.muted)),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: 22),
          Row(
            children: [
              Icon(Icons.access_time, size: 16, color: _warnaJamToko),
              const SizedBox(width: 7),
              Expanded(
                child: Text(_teksJamToko,
                    style: sans(12,
                        weight: FontWeight.w600, color: _warnaJamToko)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 42,
            child: OutlinedButton.icon(
              onPressed: _kunjungiKios,
              icon: const Icon(Icons.explore_outlined, size: 17),
              label: Text('Profil Toko',
                  style: sans(12.5, weight: FontWeight.w700)),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: const BorderSide(color: AppColors.primary),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _kunjungiKios() async {
    final kode = _kodeKios;
    if (kode.isEmpty) return;
    Kios? kios = _kiosToko;
    try {
      final daftar = await Injection.get<GetDaftarKiosUseCase>().refresh();
      for (final item in daftar) {
        if (item.kode.toUpperCase() == kode.toUpperCase()) {
          kios = item;
          break;
        }
      }
    } catch (_) {
      // Gunakan data kios yang sudah dimuat atau informasi dari buku sebagai fallback.
    }
    if (!mounted) return;
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => TokoSayaPage(
        hanyaLihat: true,
        kios: {
          'id': kios?.kode ?? kode,
          'nama': kios?.nama ?? widget.buku.namaToko,
          'pemilik': kios?.pemilik ?? widget.buku.pemilikToko,
          'status': kios?.menungguVerifikasi == true ? 'pending' : 'buka',
          'status_operasional': kios?.statusOperasional ?? _statusToko ?? 'buka',
          'foto_toko_url': kios?.avatar ?? _fotoTokoUrl,
          'jam_operasional': kios?.jamOperasional ?? widget.buku.jamBuka,
          'spesialisasi': kios?.spesialisasi ?? const <String>[],
        },
      ),
    ));
  }

  Widget _avatarTokoFallback() => ColoredBox(
        color: AppColors.sky100,
        child: const Icon(Icons.store_outlined, color: AppColors.primary),
      );

  Widget _buildRingkasan() => _card(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              const Icon(Icons.description_outlined,
                  size: 19, color: AppColors.primary),
              const SizedBox(width: 7),
              Text('Deskripsi Buku', style: sans(15, weight: FontWeight.w700)),
            ]),
            const SizedBox(height: 10),
            Text(_display(widget.buku.ringkasan),
                style: sans(13, color: AppColors.body, height: 1.55)),
          ],
        ),
      );

  Widget _buildSpesifikasi() => _card(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              const Icon(Icons.fact_check_outlined,
                  size: 19, color: AppColors.primary),
              const SizedBox(width: 7),
              Text('Spesifikasi Lengkap',
                  style: sans(15, weight: FontWeight.w700)),
            ]),
            const SizedBox(height: 8),
            _spec('Penulis', _display(widget.buku.penulis)),
            _spec('Penerbit', _display(widget.buku.penerbit)),
            _spec('Tahun Terbit', _display(widget.buku.tahunTerbit)),
            _spec('Jumlah Halaman', _display(widget.buku.jumlahHalaman)),
            _spec('Kondisi Fisik', _display(widget.buku.kondisi),
                color: AppColors.primary),
            _spec('Kategori', _display(widget.buku.kategori),
                color: AppColors.primary, last: true),
          ],
        ),
      );

  Widget _buildRekomendasi() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Rekomendasi Terkait', style: serif(18)),
                    Text('Koleksi buku lainnya',
                        style: sans(11.5, color: AppColors.muted)),
                  ],
                ),
              ),
              TextButton(
                onPressed: null,
                child: Text('Lihat Semua →',
                    style: sans(11.5,
                        weight: FontWeight.w700, color: AppColors.primary)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, constraints) {
              final lebarKartu = (constraints.maxWidth - 12) / 2;
              return SizedBox(
                height: 278,
                child: Padding(
                  padding: const EdgeInsets.all(3),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var i = 0; i < _rekomendasi.length; i++) ...[
                          if (i > 0) const SizedBox(width: 12),
                          SizedBox(
                            width: lebarKartu,
                            child: _kartuRekomendasi(_rekomendasi[i]),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      );

  Widget _kartuRekomendasi(BukuTemuan buku) => GestureDetector(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => DetailBukuPage(
              buku: buku,
              rekomendasi: _rekomendasi
                  .where((item) => item.judul != buku.judul)
                  .toList(),
            ),
          ),
        ),
        child: Material(
          color: AppColors.surfaceCard,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: const BorderSide(color: AppColors.outlineSoft),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 148,
                width: double.infinity,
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
                          source: buku.gambarUrl ?? buku.gambar,
                          fallbackAsset: buku.gambar,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(9, 5, 9, 6),
                  child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Pill(
                      buku.kategori.isEmpty ? 'Koleksi Buku' : buku.kategori,
                      fontSize: 9,
                      letterSpacing: 0,
                      weight: FontWeight.w500,
                    ),
                    const SizedBox(height: 4),
                    Text(buku.judul,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: sans(12.5,
                            weight: FontWeight.w700,
                            color: AppColors.ink,
                            height: 1.15)),
                    const SizedBox(height: 2),
                    Text(buku.penulis,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: sans(10.5, color: AppColors.muted)),
                    const SizedBox(height: 5),
                    Text(buku.harga,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: sans(12.5,
                            weight: FontWeight.w700, color: AppColors.primary)),
                    const SizedBox(height: 2),
                    Row(children: [
                      Icon(
                        Icons.circle,
                        size: 6,
                        color: buku.stokTersedia.toLowerCase().contains('habis')
                            ? Colors.deepOrange
                            : AppColors.green,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          buku.stokTersedia == 'Stok habis'
                              ? buku.stokTersedia
                              : 'Stok: ${buku.stokTersedia}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: sans(
                            9,
                            color: buku.stokTersedia.toLowerCase().contains('habis')
                                ? Colors.deepOrange
                                : AppColors.green,
                          ),
                        ),
                      ),
                    ]),
                  ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );

  Widget _spec(String label, String value,
      {Color color = AppColors.ink, bool last = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: last
            ? null
            : const Border(bottom: BorderSide(color: AppColors.slate100)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(label, style: sans(12, color: AppColors.body))),
          const SizedBox(width: 12),
          Flexible(
            child: Text(value,
                textAlign: TextAlign.right,
                style: sans(12, weight: FontWeight.w600, color: color)),
          ),
        ],
      ),
    );
  }

  String _display(String value) =>
      value.trim().isEmpty ? 'Tidak dicantumkan' : value;

  Widget _card(
          {required Widget child,
          EdgeInsets padding = const EdgeInsets.all(16)}) =>
      Container(
        padding: padding,
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.outlineSoft),
          boxShadow: const [
            BoxShadow(
              color: Color(0x090284C7),
              blurRadius: 14,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: child,
      );

  Widget _badge(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.ink.withValues(alpha: 0.75),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(text, style: sans(10, color: Colors.white)),
      );

  void _chatPenjual() {
    final buku = widget.buku;
    final kode = buku.kios.replaceFirst('Kios', '').trim();
    final daftar = Injection.get<GetDaftarKiosUseCase>().execute();
    final kios = daftar.firstWhere(
      (k) => k.kode == kode || k.nama.toLowerCase() == kode.toLowerCase(),
      // Pemasok yang belum ada di denah dibuatkan data kios sementara.
      orElse: () => Kios(
        kode: kode,
        nama: kode,
        pemilik: 'Penjual $kode',
        spesialisasi: const [],
        jumlahArsip: '-',
      ),
    );
    ChatKiosPage.buka(
      context,
      kios: kios,
      produk: ProdukChat(
        judul: buku.judul,
        harga: buku.harga,
        gambar: buku.galeri.isNotEmpty ? buku.galeri.first : buku.gambar,
      ),
    );
  }
}
