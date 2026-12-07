import 'package:flutter/material.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../chat/domain/entities/produk_chat.dart';
import '../../../chat/presentation/pages/chat_kios_page.dart';
import '../../../kios/domain/entities/kios.dart';
import '../../../kios/presentation/pages/denah_page.dart';
import '../../../kios/presentation/viewmodels/denah_viewmodel.dart';
import '../../domain/entities/buku_temuan.dart';
import '../viewmodels/koleksi_pribadi_viewmodel.dart';
import '../widgets/buku_cover.dart';
import 'detail_buku_page.dart';

/// Halaman Daftar Tersimpan (Bookmark): tab Buku Tersimpan dan Kios Favorit.
class TersimpanPage extends StatefulWidget {
  final int initialTab;

  const TersimpanPage({super.key, this.initialTab = 0});

  @override
  State<TersimpanPage> createState() => _TersimpanPageState();
}

class _TersimpanPageState extends State<TersimpanPage> {
  final TextEditingController _cari = TextEditingController();
  late final KoleksiPribadiViewModel _koleksi;
  late final DenahViewModel _denahVm;

  @override
  void initState() {
    super.initState();
    _koleksi = Injection.get<KoleksiPribadiViewModel>();
    _denahVm = Injection.get<DenahViewModel>();
  }

  @override
  void dispose() {
    _cari.dispose();
    super.dispose();
  }

  void _bukaChatBuku(BukuTemuan buku) {
    final kode = buku.kios.replaceFirst('Kios', '').trim();
    final daftar = _denahVm.daftarKios;
    final kios = daftar.firstWhere(
      (k) => k.kode.toUpperCase() == kode.toUpperCase() ||
          k.nama.toLowerCase() == kode.toLowerCase(),
      orElse: () => Kios(
        kode: kode.isEmpty ? 'A-04' : kode,
        nama: buku.namaToko == 'Tidak dicantumkan' ? 'Kios $kode' : buku.namaToko,
        pemilik: buku.pemilikToko == 'Tidak dicantumkan'
            ? 'Penjual $kode'
            : buku.pemilikToko,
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

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      initialIndex: widget.initialTab,
      child: ListenableBuilder(
        listenable: Listenable.merge([_koleksi, _denahVm]),
        builder: (context, _) {
          final bukuList = _koleksi.bukuTersimpan;
          final kiosList = _koleksi.kiosTersimpan;
          final q = _cari.text.trim().toLowerCase();

          final bukuFiltered = q.isEmpty
              ? bukuList
              : bukuList
                  .where((b) =>
                      b.judul.toLowerCase().contains(q) ||
                      b.penulis.toLowerCase().contains(q) ||
                      b.kios.toLowerCase().contains(q))
                  .toList();

          final kiosFiltered = q.isEmpty
              ? kiosList
              : kiosList.where((kode) {
                  final k = _cariKios(kode);
                  return kode.toLowerCase().contains(q) ||
                      k.nama.toLowerCase().contains(q);
                }).toList();

          return Scaffold(
            backgroundColor: AppColors.pageSoft,
            appBar: AppBar(
              backgroundColor: AppColors.glassFill,
              foregroundColor: AppColors.ink,
              elevation: 0,
              scrolledUnderElevation: 0,
              title: Text('Daftar Tersimpan', style: serif(19)),
              actions: [
                if (_koleksi.totalTersimpan > 0)
                  IconButton(
                    tooltip: 'Kosongkan daftar tersimpan',
                    icon: const Icon(Icons.delete_sweep_outlined,
                        color: AppColors.muted),
                    onPressed: _konfirmasiHapusSemua,
                  ),
              ],
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(48),
                child: Container(
                  decoration: const BoxDecoration(
                    border: Border(
                        bottom: BorderSide(color: AppColors.outlineSoft)),
                  ),
                  child: TabBar(
                    labelColor: AppColors.primaryDark,
                    unselectedLabelColor: AppColors.muted,
                    indicatorColor: AppColors.primary,
                    indicatorWeight: 3,
                    labelStyle: sans(13.5, weight: FontWeight.w700),
                    tabs: [
                      Tab(text: 'Buku (${bukuList.length})'),
                      Tab(text: 'Kios (${kiosList.length})'),
                    ],
                  ),
                ),
              ),
            ),
            body: Column(
              children: [
                if (_koleksi.totalTersimpan > 2)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                    child: TextField(
                      controller: _cari,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Cari di daftar tersimpan...',
                        hintStyle: sans(13.5, color: const Color(0xFF94A3B8)),
                        prefixIcon: const Icon(Icons.search_rounded,
                            size: 20, color: AppColors.primary),
                        suffixIcon: _cari.text.isEmpty
                            ? null
                            : IconButton(
                                icon: const Icon(Icons.cancel_rounded,
                                    size: 18, color: AppColors.border),
                                onPressed: () {
                                  _cari.clear();
                                  setState(() {});
                                },
                              ),
                        filled: true,
                        fillColor: AppColors.surfaceCard,
                        isDense: true,
                        contentPadding:
                            const EdgeInsets.symmetric(vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(999),
                          borderSide: const BorderSide(color: AppColors.outlineSoft),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(999),
                          borderSide: const BorderSide(color: AppColors.outlineSoft),
                        ),
                      ),
                    ),
                  ),
                Expanded(
                  child: TabBarView(
                    children: [
                      _tabBuku(bukuFiltered),
                      _tabKios(kiosFiltered),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Kios _cariKios(String kode) {
    return _denahVm.daftarKios.firstWhere(
      (k) => k.kode.toUpperCase() == kode.toUpperCase(),
      orElse: () => Kios(
        kode: kode,
        nama: 'Kios $kode',
        pemilik: 'Pasar Buku Wilis',
        spesialisasi: const [],
        jumlahArsip: '-',
      ),
    );
  }

  Future<void> _konfirmasiHapusSemua() async {
    final ok = await showWilisDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Kosongkan Tersimpan?', style: serif(18)),
        content: Text(
          'Semua buku dan kios yang ditandai tersimpan akan dihapus dari daftar.',
          style: sans(13.5, color: AppColors.body),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.like),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus Semua'),
          ),
        ],
      ),
    );
    if (ok == true) {
      _koleksi.bersihkanBukuTersimpan();
      _koleksi.bersihkanKiosTersimpan();
      if (mounted) pesan(context, 'Daftar tersimpan dikosongkan.');
    }
  }

  Widget _tabBuku(List<BukuTemuan> list) {
    if (list.isEmpty) {
      return _emptyState(
        icon: Icons.bookmark_border_rounded,
        title: _cari.text.isNotEmpty
            ? 'Buku tidak ditemukan'
            : 'Belum ada buku tersimpan',
        subtitle:
            'Ketuk ikon bookmark di halaman Detail Buku untuk menyimpan buku favorit atau referensi yang ingin Anda cek nanti.',
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
      itemCount: list.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, i) => _kartuBukuTersimpan(list[i]),
    );
  }

  Widget _kartuBukuTersimpan(BukuTemuan b) {
    final inWishlist = _koleksi.isWishlist(b);
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.sky200),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => DetailBukuPage(buku: b)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 72,
                  height: 96,
                  child: ColoredBox(
                    color: AppColors.sky50,
                    child: BukuCover(
                      source: b.gambarUrl ?? b.gambar,
                      fallbackAsset: b.gambar,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (b.kios.isNotEmpty)
                          Pill(
                            b.kios,
                            background: AppColors.sky100,
                            foreground: AppColors.primaryDark,
                            fontSize: 10.5,
                          ),
                        const Spacer(),
                        IconButton(
                          tooltip: inWishlist
                              ? 'Sudah di Wishlist'
                              : 'Tambah ke Wishlist',
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                              minWidth: 32, minHeight: 32),
                          icon: Icon(
                            inWishlist ? Icons.favorite : Icons.favorite_border,
                            size: 19,
                            color: inWishlist ? AppColors.like : AppColors.muted,
                          ),
                          onPressed: () {
                            final added = _koleksi.toggleWishlist(b);
                            pesan(
                              context,
                              added
                                  ? '"${b.judul}" ditambahkan ke Wishlist.'
                                  : '"${b.judul}" dihapus dari Wishlist.',
                            );
                          },
                        ),
                        IconButton(
                          tooltip: 'Hapus dari tersimpan',
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                              minWidth: 32, minHeight: 32),
                          icon: const Icon(Icons.bookmark_remove_outlined,
                              size: 19, color: AppColors.primary),
                          onPressed: () {
                            _koleksi.toggleBukuTersimpan(b);
                            pesan(context, '"${b.judul}" dihapus dari tersimpan.');
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      b.judul,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: sans(14, weight: FontWeight.w700, color: AppColors.ink),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      b.penulis,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: sans(12, color: AppColors.muted),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            b.harga,
                            style: sans(13.5,
                                weight: FontWeight.w800,
                                color: AppColors.primary),
                          ),
                        ),
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            backgroundColor: AppColors.sky50,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          onPressed: () => _bukaChatBuku(b),
                          icon: const Icon(Icons.chat_bubble_outline,
                              size: 14, color: AppColors.primary),
                          label: Text(
                            'Chat',
                            style: sans(11.5,
                                weight: FontWeight.w700,
                                color: AppColors.primary),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tabKios(List<String> codes) {
    if (codes.isEmpty) {
      return _emptyState(
        icon: Icons.storefront_outlined,
        title: _cari.text.isNotEmpty
            ? 'Kios tidak ditemukan'
            : 'Belum ada kios tersimpan',
        subtitle:
            'Ketuk ikon bookmark pada kartu detail kios di halaman Denah untuk menyimpan kios langganan Anda.',
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
      itemCount: codes.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, i) => _kartuKiosTersimpan(_cariKios(codes[i])),
    );
  }

  Widget _kartuKiosTersimpan(Kios k) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.sky200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Pill(
                'Kios ${k.kode}',
                background: AppColors.primary,
                foreground: Colors.white,
                fontSize: 11.5,
              ),
              const SizedBox(width: 8),
              Pill(
                k.tersedia ? 'Stan Tersedia' : k.labelStatus,
                background: k.buka || k.tersedia
                    ? AppColors.greenSoft
                    : const Color(0xFFFEE2E2),
                foreground: k.buka || k.tersedia
                    ? AppColors.green
                    : const Color(0xFFB91C1C),
                fontSize: 11,
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Hapus kios dari tersimpan',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.bookmark_remove_outlined,
                    size: 20, color: AppColors.primary),
                onPressed: () {
                  _koleksi.toggleKiosTersimpan(k.kode);
                  pesan(context, 'Kios ${k.kode} dihapus dari tersimpan.');
                },
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(k.nama, style: serif(18)),
          const SizedBox(height: 3),
          Text(
            k.pemilik,
            style: sans(12, color: AppColors.muted),
          ),
          if (k.spesialisasi.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final s in k.spesialisasi.take(3))
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.sky50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.sky200),
                    ),
                    child: Text(s, style: sans(11, color: AppColors.ink)),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.sky400),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => Scaffold(
                        body: SafeArea(
                          child: DenahPage(initialQuery: k.kode),
                        ),
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.map_outlined, size: 17),
                  label: const Text('Lihat Denah'),
                ),
              ),
              if (!k.tersedia) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () => ChatKiosPage.buka(context, kios: k),
                    icon: const Icon(Icons.chat_bubble_outline, size: 16),
                    label: const Text('Chat Penjual'),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _emptyState({
    required IconData icon,
    required String title,
    required String subtitle,
  }) =>
      Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: AppColors.sky100,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Icon(icon, size: 34, color: AppColors.primary),
              ),
              const SizedBox(height: 16),
              Text(title, style: serif(18), textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: sans(13, color: AppColors.muted, height: 1.5),
              ),
            ],
          ),
        ),
      );
}
