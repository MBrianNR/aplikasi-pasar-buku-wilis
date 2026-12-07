import 'package:flutter/material.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../domain/entities/kategori.dart';
import '../../domain/usecases/get_kategori_tematik_usecase.dart';
import '../viewmodels/stok_kategori_viewmodel.dart';
import 'kategori_detail_page.dart';

/// Kategori Buku: jelajah tema dan daftar lorong.
class KategoriPage extends StatefulWidget {
  final ValueChanged<int> onNavigate;
  const KategoriPage({super.key, required this.onNavigate});
  @override
  State<KategoriPage> createState() => _KategoriPageState();
}

class _KategoriPageState extends State<KategoriPage> {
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
    if (!_stokVm.termuat) {
      return _stokVm.error == null ? 'Memuat...' : 'Data tidak tersedia';
    }
    return '${_stokVm.bukuUntuk(k.kategoriApi).length} Buku';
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

  List<KategoriTematik> get _daftar => _kategoriDariKatalog;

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
              child: Row(children: [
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
