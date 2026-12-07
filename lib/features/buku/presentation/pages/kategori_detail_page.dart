import 'package:flutter/material.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../domain/entities/buku.dart';
import '../../domain/entities/buku_temuan.dart';
import '../../domain/entities/kategori.dart';
import '../viewmodels/stok_kategori_viewmodel.dart';
import '../widgets/buku_cover.dart';
import 'detail_buku_page.dart';

/// Daftar buku pada satu kartu kategori, diambil dari backend (GET /buku).
class KategoriDetailPage extends StatefulWidget {
  final KategoriTematik kategori;
  const KategoriDetailPage({super.key, required this.kategori});

  @override
  State<KategoriDetailPage> createState() => _KategoriDetailPageState();
}

class _KategoriDetailPageState extends State<KategoriDetailPage> {
  static const _menipis = 5;
  late final StokKategoriViewModel _stokVm;

  @override
  void initState() {
    super.initState();
    _stokVm = Injection.get<StokKategoriViewModel>();
    _stokVm.mulaiPantau();
  }

  @override
  void dispose() {
    _stokVm.berhenti();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final k = widget.kategori;
    return Scaffold(
      backgroundColor: AppColors.pageSoft,
      appBar: AppBar(
        backgroundColor: AppColors.glassFill,
        foregroundColor: AppColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(k.nama, style: serif(20)),
      ),
      body: ListenableBuilder(
          listenable: _stokVm, builder: (context, _) => _isi(k)),
    );
  }

  Widget _isi(KategoriTematik k) {
    final stok = _stokVm;

    if (!stok.termuat) {
      if (stok.error == null) {
        return const Center(child: CircularProgressIndicator());
      }
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.cloud_off, size: 44, color: AppColors.muted),
            const SizedBox(height: 12),
            Text(stok.error!,
                textAlign: TextAlign.center,
                style: sans(13, color: AppColors.body)),
            const SizedBox(height: 16),
            FilledButton(onPressed: stok.muat, child: const Text('Coba lagi')),
          ]),
        ),
      );
    }

    final buku = stok.bukuUntuk(k.kategoriApi);
    final eksemplar = buku.fold<int>(0, (s, b) => s + b.jumlah);

    return ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Text(k.deskripsi,
              style: sans(12.5, color: AppColors.muted, height: 1.4)),
          const SizedBox(height: 10),
          Row(children: [
            Pill('${buku.length} judul • ${formatRibuan(eksemplar)} eks',
                fontSize: 10.5, letterSpacing: 0),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                k.lorong,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: sans(11.5,
                    weight: FontWeight.w700, color: AppColors.primary),
              ),
            ),
          ]),
          const SizedBox(height: 6),
          Text('Kategori di web admin: ${k.kategoriApi.join(', ')}',
              style: sans(11.5, color: AppColors.muted)),
          const SizedBox(height: 14),
          if (buku.isEmpty)
            SoftCard(
              child: Text(
                'Belum ada buku di kategori ini. Tambahkan lewat web admin, halaman ini akan terisi sendiri.',
                style: sans(13, color: AppColors.body),
              ),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: buku.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                mainAxisExtent: 270,
              ),
              itemBuilder: (context, index) =>
                  _kartuBukuGrid(buku[index], buku),
            ),
        ]);
  }

  Widget _kartuBukuGrid(Buku b, List<Buku> daftarBuku) {
    final detailBuku = _ubahKeBukuTemuan(b);
    final rekomendasi = daftarBuku
        .where((item) => item.judul != b.judul)
        .map(_ubahKeBukuTemuan)
        .toList();

    return Material(
      color: AppColors.surfaceCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: AppColors.outlineSoft),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => DetailBukuPage(
            buku: detailBuku,
            rekomendasi: rekomendasi,
          ),
        )),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 140,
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
                              source:
                                  b.coverUrl ?? _gambarUntukKategori(b.kategori),
                              fallbackAsset: _gambarUntukKategori(b.kategori),
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 6,
                    right: 6,
                    child: WishlistHeartButton(buku: detailBuku),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(9, 6, 9, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Pill(
                      b.kategori.isEmpty ? 'Koleksi Buku' : b.kategori,
                      fontSize: 9,
                      letterSpacing: 0,
                      weight: FontWeight.w500,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      b.judul,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: sans(12.5,
                          weight: FontWeight.w700, color: AppColors.ink, height: 1.15),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      b.penulis,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: sans(10.5, color: AppColors.muted),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      b.harga > 0
                          ? 'Rp ${formatRibuan(b.harga)}'
                          : 'Tanya harga di kios',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: sans(12.5,
                          weight: FontWeight.w700, color: AppColors.primary),
                    ),
                    const SizedBox(height: 2),
                    Row(children: [
                      Icon(
                        Icons.circle,
                        size: 6,
                        color: b.jumlah > 0 ? AppColors.green : Colors.deepOrange,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          b.jumlah > 0
                              ? 'Stok: ${formatRibuan(b.jumlah)} Buku'
                              : 'Stok habis',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: sans(
                            9,
                            color: b.jumlah > 0 ? AppColors.green : Colors.deepOrange,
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
  }

  BukuTemuan _ubahKeBukuTemuan(Buku b) => BukuTemuan(
        gambar: _gambarUntukKategori(b.kategori),
        gambarUrl: b.coverUrl,
        galeri: [
          if (b.coverUrl?.trim().isNotEmpty == true) b.coverUrl!,
          ...b.fotoTambahanUrls,
        ],
        info: b.tanggal.isEmpty ? 'Stok ${b.jumlah} tersedia' : b.tanggal,
        stokTersedia: b.jumlah > 0
            ? '${formatRibuan(b.jumlah)} Buku'
            : 'Stok habis',
        judul: b.judul,
        penulis: b.penulis,
        harga:
            b.harga > 0 ? 'Rp ${formatRibuan(b.harga)}' : 'Tanya harga di kios',
        kios: b.kiosId?.trim().isNotEmpty == true ? b.kiosId! : 'Tidak dicantumkan',
        namaToko: b.pemasok.trim().isEmpty ? 'Tidak dicantumkan' : b.pemasok,
        pemilikToko: 'Tidak dicantumkan',
        lokasiToko: b.kiosId?.trim().isNotEmpty == true ? 'Kios Blok ${b.kiosId}' : 'Tidak dicantumkan',
        kategori: b.kategori,
        penerbit: b.penerbit?.trim().isNotEmpty == true ? b.penerbit! : 'Tidak dicantumkan',
        tahunTerbit: b.tahunTerbit?.trim().isNotEmpty == true ? b.tahunTerbit! : 'Tidak dicantumkan',
        jumlahHalaman: b.jumlahHalaman == null ? 'Tidak dicantumkan' : '${b.jumlahHalaman} halaman',
        kondisi: b.kondisiFisik?.trim().isNotEmpty == true ? b.kondisiFisik! : 'Tidak dicantumkan',
        jumlahTerjual: 'Tidak dicantumkan',
        jamBuka: 'Tidak dicantumkan',
        ringkasan: b.deskripsi?.trim().isNotEmpty == true ? b.deskripsi! : 'Tidak dicantumkan',
      );

  String tipisLabel(int jumlah) => jumlah < _menipis
      ? 'Stok menipis - $jumlah eksemplar'
      : 'Stok tersedia - $jumlah eksemplar';

  String _gambarUntukKategori(String kategori) {
    final nilai = kategori.toLowerCase();
    if (nilai.contains('agama') || nilai.contains('tafsir')) {
      return 'assets/images/buku_tafsir.png';
    }
    if (nilai.contains('novel') || nilai.contains('sastra')) {
      return 'assets/images/buku_bumi_manusia.png';
    }
    if (nilai.contains('komik')) return 'assets/images/kategori_5.png';
    return 'assets/images/kategori_3.png';
  }
}
