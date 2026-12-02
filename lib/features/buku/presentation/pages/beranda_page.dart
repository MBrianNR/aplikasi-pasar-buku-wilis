import 'package:flutter/material.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../main_shell/presentation/pages/main_shell.dart';
import '../../domain/entities/buku.dart';
import '../../domain/entities/buku_temuan.dart';
import '../../domain/entities/kategori.dart';
import '../../domain/usecases/get_buku_temuan_usecase.dart';
import '../../domain/usecases/get_kategori_ringkas_usecase.dart';
import '../viewmodels/stok_kategori_viewmodel.dart';
import '../widgets/buku_cover.dart';
import 'detail_buku_page.dart';
import 'scan_cover_buku_page.dart';

const _ikonKategori = [
  Icons.school_outlined,
  Icons.apartment_outlined,
  Icons.translate,
  Icons.image_outlined,
  Icons.menu_book_outlined,
  Icons.newspaper_outlined,
];

/// Beranda: sambutan, pencarian, kategori pilihan, dan temuan istimewa hari ini.
class BerandaPage extends StatefulWidget {
  final ValueChanged<int> onNavigate;
  const BerandaPage({super.key, required this.onNavigate});
  @override
  State<BerandaPage> createState() => _BerandaPageState();
}

class _BerandaPageState extends State<BerandaPage> {
  final _cari = TextEditingController();
  bool _langka = true;
  late final StokKategoriViewModel _stokVm;
  late final List<KategoriRingkas> _kategoriRingkasList;
  late final List<BukuTemuan> _bukuTemuanList;

  @override
  void initState() {
    super.initState();
    _stokVm = Injection.get<StokKategoriViewModel>();
    _kategoriRingkasList = Injection.get<GetKategoriRingkasUseCase>().execute();
    _bukuTemuanList = Injection.get<GetBukuTemuanUseCase>().execute();
    _stokVm.mulaiPantau();
  }

  @override
  void dispose() {
    _cari.dispose();
    _stokVm.berhenti();
    super.dispose();
  }

  String _eksemplar(KategoriRingkas k) {
    final n = _stokVm.jumlah(k.kategoriApi);
    return n == null ? k.eksemplar : '${formatRibuan(n)} eks';
  }

  List<KategoriRingkas> get _kategoriRingkasDariKatalog {
    if (!_stokVm.termuat) return _kategoriRingkasList;

    // Pilihan kategori kosong tetap tersedia agar bisa diisi kemudian.
    final hasil = _kategoriRingkasList.toList();
    final kategoriTersedia = hasil
        .expand((kategori) => kategori.kategoriApi)
        .map((nama) => nama.trim().toLowerCase())
        .toSet();
    final namaKategori = _stokVm.buku
        .map((buku) => buku.kategori.trim())
        .where((nama) => nama.isNotEmpty)
        .toSet()
        .toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

    for (final nama in namaKategori) {
      if (kategoriTersedia.contains(nama.toLowerCase())) continue;
      hasil.add(KategoriRingkas(
        nama,
        'Koleksi kategori $nama',
        '0 eks',
        4,
        kategoriApi: [nama],
      ));
    }
    return hasil;
  }

  String _teksUnggulan() {
    final n = _stokVm.jumlah(const ['Novel & Sastra']);
    return n == null
        ? '2.410+ Buku Tersedia'
        : '${formatRibuan(n)} Buku Tersedia';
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
      stokTersedia: buku.jumlah > 0 ? '${buku.jumlah} eksemplar tersedia' : 'Stok habis',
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

  Future<void> _bukaScannerAi() async {
    final hasil = await Navigator.push<String?>(
      context,
      MaterialPageRoute(
        builder: (_) => ScanCoverBukuPage(onNavigate: widget.onNavigate),
      ),
    );
    if (hasil != null && hasil.isNotEmpty) {
      setState(() {
        _cari.text = hasil;
      });
      if (mounted) {
        pesan(context, 'Mencari buku: $hasil');
      }
    }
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
  Widget build(BuildContext context) =>
      ListenableBuilder(listenable: _stokVm, builder: (context, _) => _isi());

  Widget _isi() => Column(children: [
        const WilisHeader(
            title: 'Pasar Buku Wilis',
            subtitle: 'MALANG • SEJAK 1980-AN',
            titleSize: 18),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              _hero(),
              const SizedBox(height: 16),
              _pencarian(),
              const SizedBox(height: 12),
              _filter(),
              const SizedBox(height: 14),
              _bannerScanAi(),
              const SizedBox(height: 24),
              _judulKategori(),
              const SizedBox(height: 12),
              _kategoriUnggulan(),
              const SizedBox(height: 12),
              _gridKategori(),
              const SizedBox(height: 28),
              Text('Temuan Istimewa Hari Ini',
                  style:
                      sans(18, weight: FontWeight.w700, color: AppColors.ink)),
              const SizedBox(height: 2),
              Text('Kurasi langsung dari tumpukan kios Wilis',
                  style: sans(12.5, color: AppColors.muted)),
              const SizedBox(height: 14),
              _temuan(),
            ],
          ),
        ),
      ]);

  Widget _hero() => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.sky200),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFE6F4FD), Color(0xFFF4FAFF)],
          ),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Pill(
            'Cagar Literasi Malang',
            icon: Icons.check_circle,
            background: Color(0xFFCDE8F8),
            foreground: AppColors.primaryDark,
            fontSize: 12,
            weight: FontWeight.w600,
            letterSpacing: 0,
          ),
          const SizedBox(height: 14),
          Text('Temukan Harta Karun\nPustaka Nusantara',
              style: serif(24, height: 1.25)),
          const SizedBox(height: 10),
          Text(
            'Lebih dari 60 kios buku antik, literatur langka, dan buku teks tersambung langsung dengan penjual Wilis.',
            style: sans(13.5, color: AppColors.body, height: 1.5),
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: AppColors.sky200),
          const SizedBox(height: 12),
          Row(children: [
            Container(
              width: 9,
              height: 9,
              decoration: const BoxDecoration(
                  color: Color(0xFF10B981), shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                '58 Kios Buka Hari Ini',
                style:
                    sans(12.5, weight: FontWeight.w700, color: AppColors.ink),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                'Koleksi Diperbarui: 15 Menit Lalu',
                textAlign: TextAlign.right,
                style: sans(10.5, color: AppColors.muted),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
            ),
          ]),
        ]),
      );

  Widget _pencarian() => Row(children: [
        Expanded(
          child: TextField(
            controller: _cari,
            onChanged: (_) => setState(() {}),
            style: sans(14, color: AppColors.ink),
            decoration: InputDecoration(
              hintText: 'Cari judul, pengarang, komik, atau kaset...',
              hintStyle: sans(13.5, color: const Color(0xFF94A3B8)),
              prefixIcon: const Icon(Icons.search, color: AppColors.primary),
              suffixIcon: Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: _bukaScannerAi,
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.document_scanner_rounded,
                            size: 19, color: Colors.white),
                      ),
                    ),
                    const SizedBox(width: 6),
                    InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => pesan(context,
                          'Filter lanjutan belum tersedia di prototipe.'),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                            color: AppColors.sky100,
                            borderRadius: BorderRadius.circular(10)),
                        child: const Icon(Icons.tune,
                            size: 20, color: AppColors.primary),
                      ),
                    ),
                  ],
                ),
              ),
              filled: true,
              fillColor: AppColors.sky50,
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: AppColors.sky200),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: AppColors.sky200),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide:
                    const BorderSide(color: AppColors.primary, width: 1.5),
              ),
            ),
          ),
        ),
      ]);

  Widget _bannerScanAi() => InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: _bukaScannerAi,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.sky200),
            gradient: const LinearGradient(
              colors: [Color(0xFFF0F9FF), Colors.white],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.06),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primary, Color(0xFF006194)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.25),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: const Icon(Icons.document_scanner_rounded,
                    color: Colors.white, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text('Wilis AI Lens',
                            style: sans(14,
                                weight: FontWeight.w800, color: AppColors.ink)),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 1.5),
                          decoration: BoxDecoration(
                            color: AppColors.greenSoft,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text('FITUR AI',
                              style: sans(9,
                                  weight: FontWeight.w800,
                                  color: AppColors.green)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Pindai cover buku untuk cari judul, estimasi harga bekas, & kios di Wilis',
                      style: sans(11.5, color: AppColors.body),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.arrow_forward_ios_rounded,
                  size: 14, color: AppColors.primary),
            ],
          ),
        ),
      );

  Widget _filter() => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          GestureDetector(
            onTap: () => setState(() => _langka = !_langka),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: _langka ? AppColors.primary : AppColors.sky50,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                    color: _langka ? AppColors.primary : AppColors.sky200),
              ),
              child: Text(
                'Buku Langka',
                style: sans(13,
                    weight: FontWeight.w700,
                    color: _langka ? Colors.white : AppColors.body),
              ),
            ),
          ),
          const SizedBox(width: 8),
          _chipDropdown('Kondisi: Bekas / Baru'),
          const SizedBox(width: 8),
          _chipDropdown('Lokasi Lorong'),
        ]),
      );

  Widget _chipDropdown(String teks) => GestureDetector(
        onTap: () =>
            pesan(context, 'Filter "$teks" belum tersedia di prototipe.'),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
          decoration: BoxDecoration(
            color: AppColors.sky50,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.sky200),
          ),
          child: Row(children: [
            Text(teks,
                style:
                    sans(13, weight: FontWeight.w500, color: AppColors.body)),
            const SizedBox(width: 2),
            const Icon(Icons.keyboard_arrow_down,
                size: 20, color: AppColors.muted),
          ]),
        ),
      );

  Widget _judulKategori() => Row(children: [
        Expanded(
          child: Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.end,
              children: [
                Text('Kategori Pilihan',
                    style: sans(18,
                        weight: FontWeight.w700, color: AppColors.ink)),
                Text('${_kategoriRingkasDariKatalog.length} Kategori',
                    style: sans(12.5, color: AppColors.muted)),
              ]),
        ),
        const SizedBox(width: 8),
        GestureDetector(
          onTap: () => widget.onNavigate(NavTab.kategori),
          child: Text('Lihat Semua ›',
              style: sans(13,
                  weight: FontWeight.w700, color: AppColors.primary)),
        ),
      ]);

  Widget _kategoriUnggulan() => GestureDetector(
        onTap: () => widget.onNavigate(NavTab.kategori),
        child: SoftCard(
          color: const Color(0xFFEFF7FD),
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Pill(
                      'PALING BANYAK DICARI',
                      background: AppColors.sky200,
                      foreground: AppColors.primaryDark,
                      fontSize: 10,
                      letterSpacing: 0.6,
                    ),
                    const SizedBox(height: 10),
                    Text('Novel & Sastra Klasik',
                        style: sans(18,
                            weight: FontWeight.w700, color: AppColors.ink)),
                    const SizedBox(height: 4),
                    Text(
                      'Pramoedya, Mochtar Lubis, Rosihan Anwar',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: sans(12.5, color: AppColors.muted),
                    ),
                    const SizedBox(height: 10),
                    Text(_teksUnggulan(),
                        style: sans(13,
                            weight: FontWeight.w700, color: AppColors.primary)),
                  ]),
            ),
            const SizedBox(width: 12),
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.sky100,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.sky200),
              ),
              child: const Icon(Icons.menu_book_outlined,
                  color: AppColors.primary, size: 26),
            ),
          ]),
        ),
      );

  Widget _gridKategori() => LayoutBuilder(builder: (context, c) {
        final lebar = (c.maxWidth - 12) / 2;
        return Wrap(spacing: 12, runSpacing: 12, children: [
          for (final k in _kategoriRingkasDariKatalog)
            SizedBox(
              width: lebar,
              child: GestureDetector(
                onTap: () => widget.onNavigate(NavTab.kategori),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.sky200),
                  ),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          IconBox(icon: _ikonKategori[k.ikon], size: 34),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(_eksemplar(k),
                                textAlign: TextAlign.right,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: sans(11, color: AppColors.muted)),
                          ),
                        ]),
                        const SizedBox(height: 10),
                        Text(k.nama,
                            style: sans(13.5,
                                weight: FontWeight.w700, color: AppColors.ink)),
                        const SizedBox(height: 2),
                        Text(
                          k.contoh,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: sans(11, color: AppColors.muted),
                        ),
                      ]),
                ),
              ),
            ),
        ]);
      });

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

  Widget _kartuBuku(BukuTemuan b) => GestureDetector(
        onTap: () => _bukaDetailBuku(b),
        child: Material(
          color: AppColors.sky50,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: AppColors.sky200),
          ),
          clipBehavior: Clip.antiAlias,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
              width: double.infinity,
              height: 165,
              child: ColoredBox(
                color: Colors.white,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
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
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        b.judul,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: sans(13.5,
                            weight: FontWeight.w700,
                            color: AppColors.ink,
                            height: 1.2),
                      ),
                      const SizedBox(height: 4),
                      Text(b.penulis,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: sans(11.5, color: AppColors.muted)),
                      const SizedBox(height: 8),
                      Text(
                        b.harga,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: sans(13,
                            weight: FontWeight.w700,
                            color: AppColors.primary),
                      ),
                    ]),
              ),
            ),
          ]),
        ),
      );
}
