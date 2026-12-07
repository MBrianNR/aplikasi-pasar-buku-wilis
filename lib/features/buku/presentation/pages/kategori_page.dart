import 'package:flutter/material.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../main_shell/presentation/pages/main_shell.dart';
import '../../domain/entities/kategori.dart';
import '../../domain/usecases/get_kategori_tematik_usecase.dart';
import '../viewmodels/stok_kategori_viewmodel.dart';
import 'kategori_detail_page.dart';

/// Kategori Buku: jelajah tema, filter kondisi fisik, dan daftar lorong.
class KategoriPage extends StatefulWidget {
  final ValueChanged<int> onNavigate;
  const KategoriPage({super.key, required this.onNavigate});
  @override
  State<KategoriPage> createState() => _KategoriPageState();
}

class _KategoriPageState extends State<KategoriPage> {
  static const _tab = ['Semua', 'Paling Populer', 'Buku Langka/Koleksi'];
  static const _populer = {'KLASIK', 'STUDI', 'POPULER', 'PESANTREN'};
  static const _langka = {'AKADEMIK', 'PERIODIK', 'LANGKA', 'PESANTREN'};

  int _tabAktif = 0;
  final _kondisi = <int>{0, 2};
  late final StokKategoriViewModel _stokVm;
  late final List<KategoriTematik> _kategoriTematikList;

  @override
  void initState() {
    super.initState();
    _stokVm = Injection.get<StokKategoriViewModel>();
    _kategoriTematikList = Injection.get<GetKategoriTematikUseCase>().execute();
    _stokVm.mulaiPantau();
  }

  @override
  void dispose() {
    _stokVm.berhenti();
    super.dispose();
  }

  String _jumlah(KategoriTematik k) {
    final n = _stokVm.jumlah(k.kategoriApi);
    return n == null ? k.jumlah : '${formatRibuan(n)} ${k.satuan}';
  }

  List<KategoriTematik> get _kategoriDariKatalog {
    if (!_stokVm.termuat) return _kategoriTematikList;

    // Pertahankan pilihan kosong; tambahkan kategori API yang belum dikenal.
    final hasil = _kategoriTematikList.toList();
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
      hasil.add(KategoriTematik(
        label: nama.toUpperCase(),
        jumlah: '0 Buku',
        nama: nama,
        deskripsi: 'Katalog buku dengan kategori $nama di Pasar Buku Wilis.',
        lorong: 'Kategori dari web admin',
        gambar: 'assets/images/kategori_8.png',
        kategoriApi: [nama],
      ));
    }
    return hasil;
  }

  List<KategoriTematik> get _daftar {
    final kategori = _kategoriDariKatalog;
    switch (_tabAktif) {
      case 1:
        return kategori.where((k) => _populer.contains(k.label)).toList();
      case 2:
        return kategori.where((k) => _langka.contains(k.label)).toList();
      default:
        return kategori;
    }
  }

  @override
  Widget build(BuildContext context) =>
      ListenableBuilder(listenable: _stokVm, builder: (context, _) => _isi());

  Widget _isi() {
    final daftar = _daftar;
    final bawahAman = 110 + MediaQuery.paddingOf(context).bottom;
    return Column(children: [
      const WilisHeader(title: 'Kategori Buku'),
      Expanded(
        child: ListView(padding: EdgeInsets.fromLTRB(16, 16, 16, bawahAman), children: [
          Row(children: [
            const Pill(
              'ARSIP WILIS',
              background: AppColors.primary,
              foreground: Colors.white,
              fontSize: 10,
              letterSpacing: 0.8,
            ),
            const SizedBox(width: 10),
            Flexible(child: Text('Malang, Jawa Timur', style: sans(12.5, color: AppColors.muted))),
          ]),
          const SizedBox(height: 12),
          Text('Jelajahi Ribuan Lembaran Bersejarah', style: serif(28, height: 1.15)),
          const SizedBox(height: 8),
          Text(
            'Pilah berdasarkan tema, selusuri lorong kios pedagang pasar buku legendaris.',
            style: sans(13.5, color: AppColors.body, height: 1.45),
          ),
          const SizedBox(height: 16),
          _tabChips(),
          const SizedBox(height: 16),
          _filterKondisi(),
          const SizedBox(height: 16),
          _kartuInfo(),
          const SizedBox(height: 24),
          Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
            Expanded(child: Text('Kategori Tematik', style: serif(22))),
            Pill(
              '${daftar.length} Kategori Pilihan',
              background: AppColors.surfaceContainer,
              foreground: AppColors.primaryDark,
              fontSize: 11.5,
              letterSpacing: 0,
            ),
          ]),
          const SizedBox(height: 14),
          if (!_stokVm.termuat && _stokVm.error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                'Server belum terhubung, jumlah buku masih angka contoh.',
                style: sans(11.5, color: AppColors.muted),
              ),
            ),
          for (final k in daftar) Padding(padding: const EdgeInsets.only(bottom: 12), child: _kartuKategori(k)),
          const SizedBox(height: 12),
          _catatan(),
        ]),
      ),
    ]);
  }

  Widget _tabChips() => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          for (var i = 0; i < _tab.length; i++)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(999),
                child: InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: () => setState(() => _tabAktif = i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                    decoration: BoxDecoration(
                      color: i == _tabAktif ? AppColors.primary : AppColors.surfaceCard,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: i == _tabAktif ? AppColors.primary : AppColors.outlineSoft,
                      ),
                      boxShadow: i == _tabAktif
                          ? [
                              BoxShadow(
                                color: AppColors.primary.withValues(alpha: 0.22),
                                blurRadius: 10,
                                offset: const Offset(0, 3),
                              ),
                            ]
                          : null,
                    ),
                    child: Text(
                      _tab[i],
                      style: sans(
                        13,
                        weight: FontWeight.w700,
                        color: i == _tabAktif ? Colors.white : AppColors.body,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ]),
      );

  Widget _filterKondisi() {
    const opsi = [
      ('Bekas Berkualitas', null),
      ('Naskah Bersejarah', Icons.menu_book_outlined),
      ('Baru & Segel', null),
    ];
    return SoftCard(
      radius: 24,
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Text(
              'PILIH KONDISI FISIK',
              style: sans(11, weight: FontWeight.w700, color: AppColors.muted, letterSpacing: 0.8),
            ),
          ),
          const Icon(Icons.filter_alt_outlined, size: 20, color: AppColors.primary),
        ]),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (var i = 0; i < opsi.length; i++)
            GestureDetector(
              onTap: () => setState(() => _kondisi.contains(i) ? _kondisi.remove(i) : _kondisi.add(i)),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                decoration: BoxDecoration(
                  color: _kondisi.contains(i) ? AppColors.surfaceContainerHigh : AppColors.surfaceCard,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: _kondisi.contains(i) ? AppColors.primary : AppColors.outlineSoft),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  if (_kondisi.contains(i))
                    const Icon(Icons.check_rounded, size: 16, color: AppColors.primaryDark)
                  else if (opsi[i].$2 != null)
                    Icon(opsi[i].$2, size: 16, color: AppColors.muted),
                  if (_kondisi.contains(i) || opsi[i].$2 != null) const SizedBox(width: 6),
                  Text(
                    opsi[i].$1,
                    style: sans(
                      12.5,
                      weight: FontWeight.w600,
                      color: _kondisi.contains(i) ? AppColors.primaryDark : AppColors.body,
                    ),
                  ),
                ]),
              ),
            ),
        ]),
      ]),
    );
  }

  Widget _kartuInfo() => SoftCard(
        radius: 24,
        padding: const EdgeInsets.all(16),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const IconBox(icon: Icons.person_pin_circle_outlined, size: 46),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Cari koleksi spesifik di lorong mana?', style: sans(13.5, weight: FontWeight.w700, color: AppColors.ink)),
              const SizedBox(height: 2),
              Text(
                'Tanyakan di forum komunitas atau langsung hubungi paguyuban kios Wilis.',
                style: sans(12, color: AppColors.muted, height: 1.4),
              ),
              const SizedBox(height: 10),
              Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 10, runSpacing: 6, children: [
                Material(
                  color: AppColors.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(999),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: () => widget.onNavigate(NavTab.forum),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Text('Tanya Forum', style: sans(12, weight: FontWeight.w700, color: AppColors.primaryDark)),
                        const SizedBox(width: 4),
                        const Icon(Icons.arrow_forward_rounded, size: 14, color: AppColors.primaryDark),
                      ]),
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: () => widget.onNavigate(NavTab.denah),
                  child: Text('Cek Denah Kios', style: sans(12.5, weight: FontWeight.w700, color: AppColors.muted)),
                ),
              ]),
            ]),
          ),
        ]),
      );

  Widget _kartuKategori(KategoriTematik k) => Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: const [
            BoxShadow(
              color: Color(0x090284C7),
              blurRadius: 14,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: AppColors.surfaceCard,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: const BorderSide(color: AppColors.outlineSoft),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => KategoriDetailPage(kategori: k))),
            child: Padding(
              padding: const EdgeInsets.all(13),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Stack(children: [
                  RoundedAsset(k.gambar, width: 96, height: 98, radius: 16),
                  Positioned(
                    left: 6,
                    top: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.86),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: Colors.white, width: 1),
                      ),
                      child: Text(
                        k.label,
                        style: sans(8.5, weight: FontWeight.w800, color: AppColors.ink, letterSpacing: 0.4),
                      ),
                    ),
                  ),
                ]),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Pill(_jumlah(k), fontSize: 10.5, letterSpacing: 0),
                      const Spacer(),
                      Container(
                        width: 28,
                        height: 28,
                        decoration: const BoxDecoration(
                          color: AppColors.surfaceContainer,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.chevron_right_rounded, size: 19, color: AppColors.primaryDark),
                      ),
                    ]),
                    const SizedBox(height: 6),
                    Text(k.nama, style: sans(15, weight: FontWeight.w700, color: AppColors.ink)),
                    const SizedBox(height: 2),
                    Text(k.deskripsi, maxLines: 1, overflow: TextOverflow.ellipsis, style: sans(11.5, color: AppColors.muted)),
                    const SizedBox(height: 8),
                    Row(children: [
                      const Icon(Icons.apartment_outlined, size: 15, color: AppColors.primary),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          k.lorong,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: sans(11.5, weight: FontWeight.w700, color: AppColors.primary),
                        ),
                      ),
                    ]),
                  ]),
                ),
              ]),
            ),
          ),
        ),
      );

  Widget _catatan() => SoftCard(
        radius: 24,
        padding: const EdgeInsets.all(18),
        child: Stack(children: [
          const Positioned(right: 0, top: 0, child: Icon(Icons.format_quote, size: 36, color: AppColors.sky200)),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Icon(Icons.format_quote, size: 20, color: AppColors.primary),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  'CATATAN PEDAGANG WILIS',
                  style: sans(11.5, weight: FontWeight.w800, color: AppColors.primary, letterSpacing: 0.8),
                ),
              ),
            ]),
            const SizedBox(height: 10),
            Text(
              '"Setiap lorong punya rahasianya sendiri. Kalau tidak menemukan judul yang kamu cari di etalase depan, mintalah penjual untuk merogoh tumpukan bagian belakang."',
              style: sans(13.5, color: AppColors.body, height: 1.5).copyWith(fontStyle: FontStyle.italic),
            ),
            const SizedBox(height: 10),
            Text('— Pak De Kios 14, Sesepuh Wilis', style: sans(12.5, weight: FontWeight.w700, color: AppColors.primaryDark)),
          ]),
        ]),
      );
}
