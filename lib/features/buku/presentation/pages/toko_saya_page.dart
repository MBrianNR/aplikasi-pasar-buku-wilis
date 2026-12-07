import 'package:flutter/material.dart';

import '../../../../core/di/injection.dart';
import '../../../auth/data/datasources/auth_remote_datasource.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/api_exception.dart';
import '../../../../core/utils/foto_lokal.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../domain/entities/buku.dart';
import '../../domain/entities/buku_temuan.dart';
import '../../domain/usecases/delete_buku_usecase.dart';
import '../../domain/usecases/get_buku_list_usecase.dart';
import 'edit_profil_toko_page.dart';
import 'detail_buku_page.dart';
import 'tambah_buku_page.dart';
import '../../../chat/presentation/pages/chat_online_pages.dart';
import '../viewmodels/stok_kategori_viewmodel.dart';
import '../widgets/buku_cover.dart';

/// Katalog buku milik kios pada halaman Toko Saya.
class TokoSayaPage extends StatefulWidget {
  final Map<String, dynamic> kios;
  final bool hanyaLihat;
  const TokoSayaPage({super.key, required this.kios, this.hanyaLihat = false});

  @override
  State<TokoSayaPage> createState() => _TokoSayaPageState();
}

class _TokoSayaPageState extends State<TokoSayaPage> {
  final _cari = TextEditingController();
  late final StokKategoriViewModel _stokVm;
  String _filter = 'Semua';
  String _namaToko = 'Toko Saya';
  String _pemilik = 'Pemilik kios';
  late String _kiosId;
  String _nomorKios = 'Kios';
  String _tahun = 'Belum dicantumkan';
  String _whatsapp = 'Belum dicantumkan';
  String _statusKios = 'Buka';
  String _statusServer = 'buka'; // buka | tutup_sementara | tutup | di_luar_jam
  String _jamBuka = 'Senin - Minggu: 08.30 - 18.00 WIB';
  late List<String> _spesialisasi;
  String? _fotoPath;
  String? _fotoUrl;
  List<Buku> _bukuPublik = const [];
  bool _publikMemuat = true;
  String? _publikError;

  @override
  void initState() {
    super.initState();
    _namaToko = widget.kios['nama']?.toString() ?? _namaToko;
    _pemilik = widget.kios['pemilik']?.toString() ?? _pemilik;
    _kiosId = widget.kios['id']?.toString() ?? '';
    _nomorKios = 'Kios $_kiosId'.trim();
    _tahun = widget.kios['tahun_berdiri']?.toString() ?? _tahun;
    _whatsapp = widget.kios['whatsapp']?.toString() ?? _whatsapp;
    final statusAwal = (widget.kios['status_operasional'] ?? widget.kios['status'])?.toString();
    _statusServer = switch (statusAwal) {
      'tutup' || 'di_luar_jam' || 'tutup_sementara' => statusAwal!,
      _ => 'buka',
    };
    _statusKios = switch (_statusServer) {
      'tutup' || 'di_luar_jam' => 'Tutup',
      'tutup_sementara' => 'Tutup Sementara',
      _ => 'Buka',
    };
    _jamBuka = widget.kios['jam_operasional']?.toString() ??
        (widget.hanyaLihat ? 'Tidak dicantumkan' : _jamBuka);
    final spesialisasiAwal = widget.kios['spesialisasi'];
    _spesialisasi = spesialisasiAwal is List
        ? spesialisasiAwal.map((item) => item.toString()).toList()
        : const [];
    _fotoUrl = widget.kios['foto_toko_url']?.toString();
    _stokVm = Injection.get<StokKategoriViewModel>();
    if (widget.hanyaLihat) {
      _muatKatalogPublik();
    } else {
      _stokVm.mulaiPantau();
    }
  }

  @override
  void dispose() {
    _cari.dispose();
    if (!widget.hanyaLihat) _stokVm.berhenti();
    super.dispose();
  }

  List<Buku> _hasil() {
    final query = _cari.text.trim().toLowerCase();
    return _bukuToko.where((buku) {
      final cocokCari = query.isEmpty ||
          buku.judul.toLowerCase().contains(query) ||
          buku.penulis.toLowerCase().contains(query);
      final cocokFilter = switch (_filter) {
        'Tersedia' => buku.jumlah > 0,
        'Habis' => buku.jumlah <= 0,
        _ => true,
      };
      return cocokCari && cocokFilter;
    }).toList()
      ..sort((a, b) => (b.id ?? 0).compareTo(a.id ?? 0));
  }

  List<Buku> get _bukuToko => (widget.hanyaLihat ? _bukuPublik : _stokVm.buku)
      .where((buku) => buku.kiosId == _kiosId)
      .toList();

  Future<void> _muatKatalogPublik() async {
    try {
      final buku = await Injection.get<GetBukuListUseCase>().execute(kiosId: _kiosId);
      if (!mounted) return;
      setState(() {
        _bukuPublik = buku;
        _publikMemuat = false;
        _publikError = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _publikMemuat = false;
        _publikError = 'Katalog buku toko gagal dimuat. Periksa koneksi lalu coba lagi.';
      });
    }
  }

  String _coverFallback(Buku buku) {
    final kategori = buku.kategori.toLowerCase();
    if (kategori.contains('kuliah') || kategori.contains('teknik')) {
      return 'assets/images/kategori_3.png';
    }
    if (kategori.contains('kamus') || kategori.contains('bahasa')) {
      return 'assets/images/kategori_4.png';
    }
    if (kategori.contains('komik')) return 'assets/images/kategori_5.png';
    if (kategori.contains('agama')) return 'assets/images/kategori_6.png';
    if (kategori.contains('majalah')) return 'assets/images/kategori_7.png';
    if (kategori.contains('sastra') || kategori.contains('novel')) {
      return 'assets/images/cover_bumi.png';
    }
    return 'assets/images/kategori_8.png';
  }

  BukuTemuan _ubahKeBukuTemuan(Buku buku) => BukuTemuan(
        gambar: _coverFallback(buku),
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
        kios: buku.kiosId?.trim().isNotEmpty == true ? buku.kiosId! : _kiosId,
        kategori: buku.kategori,
        penerbit: buku.penerbit ?? 'Tidak dicantumkan',
        tahunTerbit: buku.tahunTerbit ?? 'Tidak dicantumkan',
        jumlahHalaman: buku.jumlahHalaman == null
            ? 'Tidak dicantumkan'
            : '${buku.jumlahHalaman} halaman',
        kondisi: buku.kondisiFisik ?? 'Tidak dicantumkan',
        namaToko: _namaToko,
        pemilikToko: _pemilik,
        lokasiToko: 'Kios $_kiosId',
        jamBuka: _jamBuka,
        ringkasan: buku.deskripsi ?? 'Tidak dicantumkan',
        fotoTokoUrl: _fotoUrl,
        statusToko: _statusServer,
      );

  void _bukaDetailBuku(Buku buku) {
    final detail = _ubahKeBukuTemuan(buku);
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => DetailBukuPage(
        buku: detail,
        rekomendasi: _bukuToko
            .where((item) => item.id != buku.id)
            .map(_ubahKeBukuTemuan)
            .toList(),
      ),
    ));
  }

  Future<void> _editProfil() async {
    final profil = await Navigator.of(context).push<ProfilTokoData>(
      MaterialPageRoute(
        builder: (_) => EditProfilTokoPage(
          profil: ProfilTokoData(
            nama: _namaToko,
            pemilik: _pemilik,
            kios: _nomorKios,
            tahun: _tahun,
            whatsapp: _whatsapp,
            status: _statusKios,
            jam: _jamBuka,
            spesialisasi: _spesialisasi,
            fotoPath: _fotoPath,
            fotoUrl: _fotoUrl,
          ),
        ),
      ),
    );
    if (!mounted || profil == null) return;
    var fotoUrl = _fotoUrl;
    if (profil.fotoPath != null) {
      try {
        final fotoTersimpan = await Injection.get<AuthRemoteDataSource>().uploadStorePhoto(profil.fotoPath!);
        fotoUrl = fotoTersimpan['foto_toko_url']?.toString();
        if (mounted) setState(() { _fotoUrl = fotoUrl; _fotoPath = null; });
      } catch (error) {
        if (mounted) pesan(context, error is ApiException ? error.message : 'Foto profil toko gagal diunggah.');
        return;
      }
    }
    final statusServer = switch (profil.status) {
      'Tutup' => 'tutup',
      'Tutup Sementara' => 'tutup_sementara',
      _ => 'buka',
    };
    late final Map<String, dynamic> kiosTersimpan;
    try {
      kiosTersimpan = await Injection.get<AuthRemoteDataSource>().updateMyStoreProfile({
        'nama': profil.nama,
        'pemilik': profil.pemilik,
        'whatsapp': profil.whatsapp,
        'status_operasional': statusServer,
        'tahun_berdiri': int.tryParse(profil.tahun.trim()),
        'jam_operasional': profil.jam,
        'spesialisasi': profil.spesialisasi,
      });
      if (!mounted) return;
      setState(() {
        _kiosId = kiosTersimpan['id']?.toString() ?? _kiosId;
        _nomorKios = 'Kios $_kiosId';
        _namaToko = kiosTersimpan['nama']?.toString() ?? profil.nama;
        _pemilik = kiosTersimpan['pemilik']?.toString() ?? profil.pemilik;
        _tahun = kiosTersimpan['tahun_berdiri']?.toString() ?? 'Belum dicantumkan';
        _whatsapp = kiosTersimpan['whatsapp']?.toString() ?? profil.whatsapp;
        _statusServer = switch (kiosTersimpan['status_operasional']?.toString()) {
          'tutup' => 'tutup',
          'tutup_sementara' => 'tutup_sementara',
          _ => 'buka',
        };
        _statusKios = switch (_statusServer) {
          'tutup' => 'Tutup',
          'tutup_sementara' => 'Tutup Sementara',
          _ => 'Buka',
        };
        _jamBuka = kiosTersimpan['jam_operasional']?.toString() ?? profil.jam;
        final spesialisasiTersimpan = kiosTersimpan['spesialisasi'];
        _spesialisasi = spesialisasiTersimpan is List
            ? spesialisasiTersimpan.map((item) => item.toString()).toList()
            : profil.spesialisasi;
        _fotoUrl = fotoUrl;
        _fotoPath = null;
      });
    } catch (error) {
      if (mounted) {
        pesan(context, error is ApiException ? error.message : 'Profil toko gagal disimpan.');
      }
      return;
    }
    try {
      await _stokVm.muat();
    } catch (_) {
      // Profil sudah tersimpan; kegagalan memuat ulang katalog tidak membatalkan perubahan.
    }
  }

  Future<void> _hapusBuku(Buku buku) async {
    final konfirmasi = await showWilisDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus buku?'),
        content: Text('“${buku.judul}” akan dihapus dari katalog kios Anda.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (konfirmasi != true || buku.id == null) return;
    try {
      await Injection.get<DeleteBukuUseCase>().execute(buku.id!);
      if (!mounted) return;
      pesan(context, 'Buku berhasil dihapus.');
      await _stokVm.muat();
    } catch (error) {
      if (!mounted) return;
      pesan(context, error is ApiException ? error.message : 'Buku gagal dihapus. Coba lagi.');
    }
  }

  Future<void> _editBuku(Buku buku) async {
    final berhasil = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => TambahBukuPage(kiosId: _kiosId, buku: buku),
      ),
    );
    if (berhasil == true) _stokVm.muat();
  }

  void _fiturBelumTersedia(String fitur) =>
      pesan(context, '$fitur belum tersedia. Pengelolaan buku dilakukan melalui website admin.');

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.pageSoft,
        body: SafeArea(
          child: Column(children: [
            _header(),
            Expanded(
              child: ListenableBuilder(
                listenable: _stokVm,
                builder: (context, _) => ListView(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                  children: [
                    _profilToko(),
                    const SizedBox(height: 12),
                    if (!widget.hanyaLihat) SizedBox(
                      height: 48,
                      child: FilledButton.icon(
                        onPressed: () async {
                          final berhasil = await Navigator.of(context).push<bool>(
                            MaterialPageRoute(
                              builder: (_) => TambahBukuPage(kiosId: _kiosId),
                            ),
                          );
                          if (berhasil == true) _stokVm.muat();
                        },
                        icon: const Icon(Icons.add_circle_outline),
                        label: Text('+ Tambah Buku Baru', style: sans(15, weight: FontWeight.w700, color: Colors.white)),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primaryDark,
                          shape: const StadiumBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _pencarian(),
                    const SizedBox(height: 12),
                    _filterBuku(),
                    const SizedBox(height: 18),
                    _judulKatalog(),
                    const SizedBox(height: 12),
                    if (widget.hanyaLihat
                        ? _publikMemuat
                        : !_stokVm.termuat && _stokVm.error == null)
                      const Padding(
                        padding: EdgeInsets.all(36),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if ((widget.hanyaLihat ? _publikError : _stokVm.error) != null && _bukuToko.isEmpty)
                      _statusKosong(widget.hanyaLihat
                          ? _publikError!
                          : 'Katalog belum dapat dimuat. Periksa koneksi lalu coba lagi.')
                    else if (_hasil().isEmpty)
                      _statusKosong('Tidak ada buku yang cocok dengan pencarian ini.')
                    else
                      _gridBuku(_hasil()),
                  ],
                ),
              ),
            ),
          ]),
        ),
      );

  Widget _header() => Container(
        height: 58,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: const BoxDecoration(
          color: AppColors.glassFill,
          border: Border(bottom: BorderSide(color: AppColors.outlineSoft)),
        ),
        child: Row(children: [
          Material(
            color: AppColors.surfaceContainer,
            shape: const CircleBorder(),
            child: IconButton(
              onPressed: () => Navigator.maybePop(context),
              icon: const Icon(Icons.arrow_back_rounded, color: AppColors.primaryDark, size: 20),
            ),
          ),
          Expanded(child: Text(widget.hanyaLihat ? 'Profil Toko' : 'Toko Saya', textAlign: TextAlign.center, style: serif(19))),
          const WilisBookmarkButton(),
          const ChatNotificationsBell(),
        ]),
      );

  Widget _profilToko() => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.outlineSoft),
          boxShadow: const [
            BoxShadow(color: Color(0x090284C7), blurRadius: 12, offset: Offset(0, 4)),
          ],
        ),
        child: Row(children: [
          CircleAvatar(
            radius: 27,
            backgroundColor: AppColors.sky100,
            child: ClipOval(
              child: SizedBox(
                width: 54,
                height: 54,
                child: _fotoPath != null
                    ? fotoLokal(_fotoPath!, width: 54, height: 54, fit: BoxFit.cover)
                    : _fotoUrl != null && _fotoUrl!.isNotEmpty
                        ? Image.network(
                            _fotoUrl!,
                            width: 54,
                            height: 54,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const Icon(
                              Icons.store_outlined,
                              size: 27,
                              color: AppColors.primaryDark,
                            ),
                          )
                        : const Icon(
                            Icons.store_outlined,
                            size: 27,
                            color: AppColors.primaryDark,
                          ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 7, children: [
                Text(_namaToko, style: sans(16, weight: FontWeight.w700)),
                Pill(
                  'Kios $_statusKios',
                  background: _statusKios == 'Buka' ? const Color(0xFFE8FFF4) : const Color(0xFFFEE2E2),
                  foreground: _statusKios == 'Buka' ? AppColors.green : const Color(0xFFB91C1C),
                  fontSize: 10,
                ),
              ]),
              const SizedBox(height: 8),
              Text('$_nomorKios • $_pemilik', style: sans(11, color: AppColors.muted)),
              const SizedBox(height: 5),
              if (_spesialisasi.isEmpty)
                const SizedBox.shrink()
              else
                Wrap(
                  spacing: 5,
                  runSpacing: 4,
                  children: _spesialisasi.map((kategori) => Container(
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.sizeOf(context).width - 150,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainer,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      kategori,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: sans(9, weight: FontWeight.w600, color: AppColors.primaryDark),
                    ),
                  )).toList(),
                ),
              const SizedBox(height: 5),
              Row(children: [
                ListenableBuilder(
                  listenable: _stokVm,
                  builder: (context, _) => Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.menu_book_outlined, size: 13, color: AppColors.primary),
                    const SizedBox(width: 4),
                    Text('${_bukuToko.length} Buku', style: sans(11, color: AppColors.primary)),
                  ]),
                ),
                if (!widget.hanyaLihat) ...[
                  const Spacer(),
                  TextButton.icon(
                    onPressed: _editProfil,
                    icon: const Icon(Icons.edit, size: 13),
                    label: Text('Edit Profil', style: sans(10, weight: FontWeight.w700)),
                    style: TextButton.styleFrom(backgroundColor: const Color(0xFFEEF0FF), visualDensity: VisualDensity.compact),
                  ),
                ],
              ]),
            ]),
          ),
        ]),
      );

  Widget _pencarian() => Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: AppColors.outlineSoft),
        ),
        child: Row(children: [
          const Icon(Icons.search, size: 20, color: AppColors.primaryDark),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _cari,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(border: InputBorder.none, hintText: 'Cari judul buku', hintStyle: sans(13, color: AppColors.muted)),
              style: sans(13),
            ),
          ),
        ]),
      );

  Widget _filterBuku() {
    final semua = _bukuToko.length;
    final tersedia = _bukuToko.where((buku) => buku.jumlah > 0).length;
    final habis = semua - tersedia;
    return Wrap(spacing: 8, children: [
      _chipFilter('Semua', semua),
      _chipFilter('Tersedia', tersedia),
      _chipFilter('Habis', habis),
    ]);
  }

  Widget _chipFilter(String label, int jumlah) {
    final aktif = _filter == label;
    return ChoiceChip(
      selected: aktif,
      onSelected: (_) => setState(() => _filter = label),
      label: Text('$label  $jumlah', style: sans(11, weight: FontWeight.w600, color: aktif ? Colors.white : AppColors.primaryDark)),
      selectedColor: AppColors.primaryDark,
      backgroundColor: Colors.white,
      side: BorderSide(color: aktif ? AppColors.primaryDark : AppColors.sky200),
      showCheckmark: false,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      visualDensity: VisualDensity.compact,
    );
  }

  Widget _judulKatalog() => Row(children: [
        Expanded(child: Text('Katalog Buku Kios  (${_bukuToko.length} judul)', style: sans(14, weight: FontWeight.w700))),
        TextButton.icon(
          onPressed: () => _fiturBelumTersedia('Pengurutan katalog'),
          iconAlignment: IconAlignment.end,
          icon: const Icon(Icons.keyboard_arrow_down, size: 16),
          label: Text('Terbaru', style: sans(11, color: AppColors.primaryDark)),
        ),
      ]);

  Widget _gridBuku(List<Buku> buku) => GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: buku.length,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          // Profil Toko memakai ukuran kartu katalog umum; Toko Saya tetap
          // lebih tinggi untuk menyediakan ruang tombol Edit dan Hapus.
          mainAxisExtent: widget.hanyaLihat ? 270 : 366,
        ),
        itemBuilder: (context, index) => _kartuBuku(buku[index]),
      );

  Widget _kartuBuku(Buku buku) => GestureDetector(
        onTap: widget.hanyaLihat ? () => _bukaDetailBuku(buku) : null,
        child: Container(
        padding: EdgeInsets.all(widget.hanyaLihat ? 7 : 10),
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.outlineSoft),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
            height: widget.hanyaLihat ? 140 : 165,
            width: double.infinity,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.surfaceLow,
                borderRadius: BorderRadius.circular(15),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
                child: Center(
                  child: AspectRatio(
                    aspectRatio: 3 / 4,
                    child: BukuCover(
                      source: buku.coverUrl ?? '',
                      fallbackAsset: _coverFallback(buku),
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
            ),
          ),
          SizedBox(height: widget.hanyaLihat ? 3 : 7),
          Pill(buku.kategori.isEmpty ? 'Koleksi Buku' : buku.kategori, fontSize: 9, letterSpacing: 0, weight: FontWeight.w500),
          SizedBox(height: widget.hanyaLihat ? 2 : 6),
          Text(buku.judul, maxLines: 2, overflow: TextOverflow.ellipsis, style: sans(widget.hanyaLihat ? 12 : 13, weight: FontWeight.w700, height: widget.hanyaLihat ? 1.1 : 1.25)),
          SizedBox(height: widget.hanyaLihat ? 2 : 3),
          Text(buku.penulis, maxLines: 1, overflow: TextOverflow.ellipsis, style: sans(widget.hanyaLihat ? 9.5 : 10.5, color: AppColors.muted)),
          SizedBox(height: widget.hanyaLihat ? 3 : 8),
          Text('Rp ${formatRibuan(buku.harga)}', style: sans(widget.hanyaLihat ? 12.5 : 14, weight: FontWeight.w800, color: AppColors.primaryDark)),
          SizedBox(height: widget.hanyaLihat ? 1 : 2),
          Row(children: [
            Icon(Icons.circle, size: widget.hanyaLihat ? 6 : 7, color: buku.jumlah > 0 ? const Color(0xFF10B981) : Colors.orange),
            const SizedBox(width: 4),
            Expanded(child: Text(buku.jumlah > 0 ? 'Stok: ${formatRibuan(buku.jumlah)} Buku' : 'Stok habis', style: sans(widget.hanyaLihat ? 9 : 10, color: buku.jumlah > 0 ? AppColors.green : Colors.deepOrange))),
          ]),
          if (!widget.hanyaLihat) const Spacer(),
          if (!widget.hanyaLihat) Row(children: [
            Expanded(
              child: SizedBox(
                height: 34,
                child: TextButton.icon(
                  onPressed: () => _editBuku(buku),
                  icon: const Icon(Icons.edit_note, size: 16),
                  label: Text('Edit', style: sans(11, weight: FontWeight.w700)),
                  style: TextButton.styleFrom(backgroundColor: const Color(0xFFEEF0FF), foregroundColor: AppColors.primaryDark, padding: EdgeInsets.zero),
                ),
              ),
            ),
            const SizedBox(width: 6),
            SizedBox(
              height: 34,
              width: 34,
              child: IconButton.filledTonal(
                onPressed: () => _hapusBuku(buku),
                icon: const Icon(Icons.delete_outline, size: 17),
                style: IconButton.styleFrom(backgroundColor: const Color(0xFFFFEEEE), foregroundColor: Colors.red),
                padding: EdgeInsets.zero,
              ),
            ),
          ]),
        ]),
      ),
      );

  Widget _statusKosong(String teks) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 36),
        child: Center(child: Text(teks, textAlign: TextAlign.center, style: sans(13, color: AppColors.muted))),
      );
}
