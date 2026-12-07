import 'package:flutter/material.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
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

enum _WishlistFilter { semua, katalog, pribadi }

/// Halaman Wishlist: daftar buku yang diinginkan dari katalog maupun catatan berburu buku langka.
class WishlistPage extends StatefulWidget {
  const WishlistPage({super.key});

  @override
  State<WishlistPage> createState() => _WishlistPageState();
}

class _WishlistPageState extends State<WishlistPage> {
  late final KoleksiPribadiViewModel _koleksi;
  late final DenahViewModel _denahVm;
  _WishlistFilter _filter = _WishlistFilter.semua;

  @override
  void initState() {
    super.initState();
    _koleksi = Injection.get<KoleksiPribadiViewModel>();
    _denahVm = Injection.get<DenahViewModel>();
  }

  void _bukaChat(BukuTemuan buku) {
    final kode = buku.kios.replaceFirst('Kios', '').trim();
    final kios = _denahVm.daftarKios.firstWhere(
      (k) =>
          k.kode.toUpperCase() == kode.toUpperCase() ||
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

  Future<void> _bukaTambahCatatanSheet() async {
    final judulCtrl = TextEditingController();
    final penulisCtrl = TextEditingController();
    final hargaCtrl = TextEditingController();
    final catatanCtrl = TextEditingController();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
          decoration: const BoxDecoration(
            color: AppColors.surfaceLow,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.slate200,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text('Catat Buku Impian', style: serif(20)),
                const SizedBox(height: 4),
                Text(
                  'Simpan judul buku yang sedang Anda cari saat berkunjung ke Pasar Buku Wilis.',
                  style: sans(12.5, color: AppColors.muted),
                ),
                const SizedBox(height: 14),
                _input(judulCtrl, 'Judul buku yang dicari *',
                    hint: 'Contoh: Babad Tanah Jawi'),
                const SizedBox(height: 10),
                _input(penulisCtrl, 'Penulis / Penerbit (opsional)',
                    hint: 'Contoh: Balai Pustaka'),
                const SizedBox(height: 10),
                _input(hargaCtrl, 'Perkiraan budget (opsional)',
                    hint: 'Contoh: Rp 75.000',
                    keyboard: TextInputType.number),
                const SizedBox(height: 10),
                _input(catatanCtrl, 'Catatan edisi / kondisi (opsional)',
                    hint: 'Contoh: Cetakan lama, kondisi sampul rapi',
                    maxLines: 2),
                const SizedBox(height: 16),
                PrimaryButton(
                  text: 'Simpan ke Wishlist',
                  icon: Icons.favorite_border,
                  onPressed: () {
                    if (judulCtrl.text.trim().isEmpty) {
                      pesan(ctx, 'Judul buku wajib diisi.');
                      return;
                    }
                    _koleksi.tambahWishlistManual(
                      judul: judulCtrl.text,
                      penulis: penulisCtrl.text,
                      perkiraanHarga: hargaCtrl.text,
                      catatan: catatanCtrl.text,
                    );
                    Navigator.pop(ctx);
                    pesan(context, 'Buku impian ditambahkan ke Wishlist.');
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _input(
    TextEditingController ctrl,
    String label, {
    String? hint,
    int maxLines = 1,
    TextInputType? keyboard,
  }) =>
      TextField(
        controller: ctrl,
        maxLines: maxLines,
        keyboardType: keyboard,
        style: sans(14, color: AppColors.ink),
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          labelStyle: sans(13, color: AppColors.muted),
          hintStyle: sans(13, color: const Color(0xFF94A3B8)),
          filled: true,
          fillColor: AppColors.sky50,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.sky200),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.sky200),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _koleksi,
      builder: (context, _) {
        final semua = _koleksi.wishlist;
        final filtered = switch (_filter) {
          _WishlistFilter.semua => semua,
          _WishlistFilter.katalog => semua.where((e) => e.dariKatalog).toList(),
          _WishlistFilter.pribadi =>
            semua.where((e) => !e.dariKatalog).toList(),
        };
        final estimasi = _koleksi.estimasiTotalWishlist;

        return Scaffold(
          backgroundColor: AppColors.pageSoft,
          appBar: AppBar(
            backgroundColor: AppColors.glassFill,
            foregroundColor: AppColors.ink,
            elevation: 0,
            scrolledUnderElevation: 0,
            title: Text('Wishlist Buku', style: serif(19)),
            actions: [
              if (semua.isNotEmpty)
                IconButton(
                  tooltip: 'Kosongkan wishlist',
                  icon: const Icon(Icons.delete_sweep_outlined,
                      color: AppColors.muted),
                  onPressed: _konfirmasiHapusSemua,
                ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: _bukaTambahCatatanSheet,
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            shape: const StadiumBorder(),
            icon: const Icon(Icons.add_rounded),
            label: Text('Catat Buku Impian',
                style: sans(13.5, weight: FontWeight.w700, color: Colors.white)),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 92),
            children: [
              SoftCard(
                radius: 18,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFE4E6),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.favorite,
                              color: AppColors.like, size: 22),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Daftar Buku Impian',
                                  style: sans(15,
                                      weight: FontWeight.w800,
                                      color: AppColors.ink)),
                              Text(
                                '${semua.length} buku tercatat di wishlist Anda',
                                style: sans(12, color: AppColors.muted),
                              ),
                            ],
                          ),
                        ),
                        Pill(
                          '${semua.length} Item',
                          background: const Color(0xFFFFE4E6),
                          foreground: AppColors.like,
                          fontSize: 11,
                        ),
                      ],
                    ),
                    if (estimasi > 0) ...[
                      const SizedBox(height: 12),
                      const Divider(height: 1, color: AppColors.sky200),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: Text('Estimasi Total Anggaran :',
                                style: sans(12.5, color: AppColors.muted)),
                          ),
                          Text(
                            'Rp ${formatRibuan(estimasi)}',
                            style: sans(15,
                                weight: FontWeight.w800,
                                color: AppColors.primary),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  _chip('Semua (${semua.length})', _WishlistFilter.semua),
                  _chip(
                    'Dari Katalog (${semua.where((e) => e.dariKatalog).length})',
                    _WishlistFilter.katalog,
                  ),
                  _chip(
                    'Catatan Pribadi (${semua.where((e) => !e.dariKatalog).length})',
                    _WishlistFilter.pribadi,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (filtered.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 36),
                  child: Column(
                    children: [
                      Container(
                        width: 68,
                        height: 68,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFE4E6),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Icon(Icons.favorite_border,
                            size: 34, color: AppColors.like),
                      ),
                      const SizedBox(height: 14),
                      Text('Wishlist masih kosong', style: serif(18)),
                      const SizedBox(height: 6),
                      Text(
                        'Ketuk ikon hati pada buku di Beranda/Kategori, atau tekan "Catat Buku Impian" untuk menulis buku yang sedang dicari.',
                        textAlign: TextAlign.center,
                        style: sans(13, color: AppColors.muted, height: 1.5),
                      ),
                    ],
                  ),
                )
              else
                for (final item in filtered) ...[
                  _kartuWishlist(item),
                  const SizedBox(height: 12),
                ],
            ],
          ),
        );
      },
    );
  }

  Widget _chip(String label, _WishlistFilter f) {
    final active = _filter == f;
    return ChoiceChip(
      label: Text(
        label,
        style: sans(12,
            weight: FontWeight.w600,
            color: active ? Colors.white : AppColors.body),
      ),
      selected: active,
      selectedColor: AppColors.primary,
      backgroundColor: Colors.white,
      side: BorderSide(color: active ? AppColors.primary : AppColors.sky200),
      onSelected: (_) => setState(() => _filter = f),
    );
  }

  Widget _kartuWishlist(WishlistItem item) {
    final b = item.buku;
    if (b == null) {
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
                const Pill(
                  'Catatan Pencarian',
                  background: Color(0xFFFFF4D6),
                  foreground: Color(0xFF9A6700),
                  fontSize: 10.5,
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Hapus dari wishlist',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.delete_outline,
                      size: 20, color: AppColors.muted),
                  onPressed: () {
                    _koleksi.hapusWishlistById(item.id);
                    pesan(context, '"${item.judul}" dihapus dari Wishlist.');
                  },
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(item.judul, style: serif(17)),
            if (item.penulis.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(item.penulis, style: sans(12.5, color: AppColors.muted)),
            ],
            if (item.catatan.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(item.catatan,
                  style: sans(12.5, color: AppColors.body, height: 1.4)),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                if (item.perkiraanHarga.isNotEmpty)
                  Expanded(
                    child: Text(
                      'Budget: ${item.perkiraanHarga}',
                      style: sans(13,
                          weight: FontWeight.w700, color: AppColors.primary),
                    ),
                  )
                else
                  const Spacer(),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.sky400),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11)),
                  ),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const Scaffold(
                        body: SafeArea(child: DenahPage()),
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.map_outlined, size: 16),
                  label: const Text('Cari di Denah'),
                ),
              ],
            ),
          ],
        ),
      );
    }

    final saved = _koleksi.isBukuTersimpan(b);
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
                          tooltip:
                              saved ? 'Sudah di Tersimpan' : 'Simpan (Bookmark)',
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                              minWidth: 32, minHeight: 32),
                          icon: Icon(
                            saved ? Icons.bookmark : Icons.bookmark_border,
                            size: 19,
                            color: saved ? AppColors.primary : AppColors.muted,
                          ),
                          onPressed: () {
                            final now = _koleksi.toggleBukuTersimpan(b);
                            pesan(
                              context,
                              now
                                  ? '"${b.judul}" disimpan ke Daftar Tersimpan.'
                                  : '"${b.judul}" dihapus dari Tersimpan.',
                            );
                          },
                        ),
                        IconButton(
                          tooltip: 'Hapus dari wishlist',
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                              minWidth: 32, minHeight: 32),
                          icon: const Icon(Icons.favorite,
                              size: 19, color: AppColors.like),
                          onPressed: () {
                            _koleksi.hapusWishlistById(item.id);
                            pesan(context, '"${b.judul}" dihapus dari Wishlist.');
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      b.judul,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: sans(14,
                          weight: FontWeight.w700, color: AppColors.ink),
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
                          onPressed: () => _bukaChat(b),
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

  Future<void> _konfirmasiHapusSemua() async {
    final ok = await showWilisDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Kosongkan Wishlist?', style: serif(18)),
        content: Text(
          'Semua buku dan catatan impian di Wishlist akan dihapus.',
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
      _koleksi.bersihkanWishlist();
      if (mounted) pesan(context, 'Wishlist dikosongkan.');
    }
  }
}
