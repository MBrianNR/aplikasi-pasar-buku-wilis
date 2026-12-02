import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../auth/data/datasources/auth_remote_datasource.dart';
import '../../../auth/presentation/pages/login_page.dart';
import '../../../kios/domain/entities/kios.dart';
import '../../domain/entities/lampiran_foto.dart';
import '../../domain/entities/penjual_chat.dart';
import '../../domain/entities/produk_chat.dart';
import '../../domain/usecases/get_pesan_chat_usecase.dart';
import '../../domain/usecases/get_produk_chat_usecase.dart';
import '../../domain/usecases/hapus_percakapan_usecase.dart';
import '../../domain/usecases/kirim_pesan_usecase.dart';
import '../../domain/usecases/terima_balasan_usecase.dart';
import '../viewmodels/chat_viewmodel.dart';
import '../widgets/gelembung_chat.dart';
import '../widgets/kolom_input_chat.dart';
import '../widgets/saran_cepat.dart';
import 'chat_online_pages.dart';

/// Chat pengunjung dengan penjual satu kios. Setiap kios punya percakapannya
/// sendiri; [produk] (opsional) menampilkan buku yang sedang ditanyakan.
class ChatKiosPage extends StatefulWidget {
  final Kios kios;
  final ProdukChat? produk;

  const ChatKiosPage({super.key, required this.kios, this.produk});

  /// Buka chat kios sebagai halaman baru.
  static Future<void> buka(BuildContext context, {required Kios kios, ProdukChat? produk}) async {
    final auth = Injection.get<AuthRemoteDataSource>();
    if (auth.currentUser == null) {
      await Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginPage(returnToCaller: true)));
      if (!context.mounted || auth.currentUser == null) return;
    }
    if (!context.mounted) return;
    await Navigator.push(context, MaterialPageRoute(builder: (_) => ChatOnlinePage(kios: kios, produk: produk)));
  }

  @override
  State<ChatKiosPage> createState() => _ChatKiosPageState();
}

class _ChatKiosPageState extends State<ChatKiosPage> {
  static const _latar = Color(0xFFFAF8FF);

  late final PenjualChat _penjual;
  late final ChatViewModel _vm;
  final TextEditingController _kontrol = TextEditingController();
  final ScrollController _gulir = ScrollController();
  final FocusNode _fokus = FocusNode();
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    final k = widget.kios;
    _penjual = PenjualChat(
      kodeKios: k.kode,
      nama: k.pemilik.split(' (').first,
      namaToko: k.nama.replaceFirst('Toko Buku ', 'Toko '),
      buka: k.buka,
      tutup: k.tutup,
      avatar: k.avatar,
    );
    _vm = ChatViewModel(
      penjual: _penjual,
      produk: widget.produk,
      getPesanChatUseCase: Injection.get<GetPesanChatUseCase>(),
      getProdukChatUseCase: Injection.get<GetProdukChatUseCase>(),
      kirimPesanUseCase: Injection.get<KirimPesanUseCase>(),
      terimaBalasanUseCase: Injection.get<TerimaBalasanUseCase>(),
      hapusPercakapanUseCase: Injection.get<HapusPercakapanUseCase>(),
    );
    _vm.addListener(_onVmBerubah);
    _gulirKeBawah(animasi: false);
  }

  @override
  void dispose() {
    _vm.removeListener(_onVmBerubah);
    _vm.dispose();
    _kontrol.dispose();
    _gulir.dispose();
    _fokus.dispose();
    super.dispose();
  }

  void _onVmBerubah() => _gulirKeBawah();

  void _gulirKeBawah({bool animasi = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_gulir.hasClients) return;
      if (animasi) {
        _gulir.animateTo(
          _gulir.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      } else {
        _gulir.jumpTo(_gulir.position.maxScrollExtent);
        // Tinggi item yang belum terbangun baru diketahui setelah frame ini.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_gulir.hasClients) _gulir.jumpTo(_gulir.position.maxScrollExtent);
        });
      }
    });
  }

  // ---------- Aksi ----------

  void _kirimTeks() {
    final teks = _kontrol.text.trim();
    if (teks.isEmpty) return;
    _kontrol.clear();
    _vm.kirim(teks);
    _fokus.requestFocus();
  }

  void _kirimSaran(String teks) => _vm.kirim(teks);

  void _lampirkan() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (context) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const IconBox(icon: Icons.photo_camera_outlined),
            title: Text('Ambil foto', style: sans(15, weight: FontWeight.w600, color: AppColors.ink)),
            onTap: () {
              Navigator.pop(context);
              _ambilFoto(ImageSource.camera);
            },
          ),
          ListTile(
            leading: const IconBox(icon: Icons.photo_library_outlined),
            title: Text('Pilih dari galeri', style: sans(15, weight: FontWeight.w600, color: AppColors.ink)),
            onTap: () {
              Navigator.pop(context);
              _ambilFoto(ImageSource.gallery);
            },
          ),
          const SizedBox(height: 8),
        ]),
      ),
    );
  }

  Future<void> _ambilFoto(ImageSource sumber) async {
    try {
      final foto = await _picker.pickImage(source: sumber, imageQuality: 85, maxWidth: 1600);
      if (foto == null || !mounted) return;
      final bytes = await foto.readAsBytes();
      if (!mounted) return;
      await _vm.kirim('', foto: [LampiranFoto(bytes: bytes)]);
    } on PlatformException catch (error) {
      if (!mounted) return;
      final izinDitolak = error.code.toLowerCase().contains('denied') ||
          error.code.toLowerCase().contains('permission');
      pesan(
        context,
        izinDitolak
            ? 'Izin ditolak. Izinkan akses Kamera/Foto untuk Pasar Buku Wilis di Setelan HP.'
            : 'Foto tidak dapat dibuka: ${error.message ?? error.code}',
      );
    } catch (_) {
      if (!mounted) return;
      pesan(context, 'Foto tidak dapat dilampirkan.');
    }
  }

  Future<void> _konfirmasiHapus() async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Hapus percakapan?', style: serif(18)),
        content: Text(
          'Seluruh pesan dengan ${_penjual.nama} akan dihapus dari perangkat ini.',
          style: sans(13.5, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Hapus', style: sans(14, weight: FontWeight.w700, color: AppColors.like)),
          ),
        ],
      ),
    );
    if (ya != true || !mounted) return;
    _vm.hapusPercakapan();
    pesan(context, 'Percakapan dihapus.');
  }

  void _menuDipilih(String nilai) {
    if (nilai == 'info') _tampilkanInfoKios();
    if (nilai == 'hapus') _konfirmasiHapus();
  }

  void _tampilkanInfoKios() {
    final k = widget.kios;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Pill('Kios ${k.kode}',
                  background: AppColors.primary, foreground: Colors.white, fontSize: 12, letterSpacing: 0),
              const SizedBox(width: 8),
              Flexible(
                child: Pill(
                  k.buka ? 'Buka (Tutup ${k.tutup})' : 'Tutup',
                  icon: Icons.schedule,
                  background: k.buka ? AppColors.greenSoft : AppColors.slate200,
                  foreground: k.buka ? AppColors.green : AppColors.muted,
                  fontSize: 11.5,
                  letterSpacing: 0,
                ),
              ),
            ]),
            const SizedBox(height: 10),
            Text(k.nama.startsWith('Toko') ? k.nama : 'Toko Buku ${k.nama}', style: serif(22, height: 1.2)),
            const SizedBox(height: 8),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.person_outline, size: 18, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(child: Text(k.pemilik, style: sans(12.5, height: 1.4))),
            ]),
            const SizedBox(height: 14),
            Text(
              'KOLEKSI SPESIALISASI KIOS',
              style: sans(10.5, weight: FontWeight.w800, color: AppColors.primaryDark, letterSpacing: 0.8),
            ),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final s in k.spesialisasi)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: AppColors.sky50,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.sky200),
                  ),
                  child: Text(s, style: sans(12.5, weight: FontWeight.w500, color: AppColors.ink)),
                ),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: Text('Jumlah Arsip Terdata :', style: sans(12.5, color: AppColors.muted))),
              Text(k.jumlahArsip, style: sans(15, weight: FontWeight.w800, color: AppColors.primary)),
            ]),
            const SizedBox(height: 16),
            PrimaryButton(text: 'Kembali ke Chat', onPressed: () => Navigator.pop(context)),
          ]),
        ),
      ),
    );
  }

  // ---------- Tampilan ----------

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: _latar,
        body: SafeArea(
          child: ListenableBuilder(
            listenable: _vm,
            builder: (context, _) {
              final produk = _vm.produk;
              return Column(children: [
                _header(),
                if (produk != null) _kartuProduk(produk),
                Expanded(child: _daftarPesan()),
                BarisSaranCepat(onPilih: _kirimSaran),
                KolomInputChat(
                  kontrol: _kontrol,
                  fokus: _fokus,
                  onKirim: _kirimTeks,
                  onLampirkan: _lampirkan,
                  onMic: () => pesan(context, 'Pesan suara belum tersedia di prototipe.'),
                ),
              ]);
            },
          ),
        ),
      );

  Widget _header() => Container(
        height: 64,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(bottom: BorderSide(color: AppColors.slate200)),
        ),
        child: Row(children: [
          IconButton(
            tooltip: 'Kembali',
            icon: const Icon(Icons.arrow_back, color: AppColors.ink),
            onPressed: () => Navigator.maybePop(context),
          ),
          _avatarHeader(),
          const SizedBox(width: 12),
          Expanded(
            child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                _penjual.nama,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: sans(17, weight: FontWeight.w700, color: AppColors.ink),
              ),
              Text(
                _vm.penjualMengetik ? 'sedang mengetik...' : _penjual.subjudul,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: sans(
                  12,
                  weight: FontWeight.w500,
                  color: _vm.penjualMengetik ? AppColors.green : AppColors.muted,
                ),
              ),
            ]),
          ),
          IconButton(
            tooltip: 'Info kios',
            icon: const Icon(Icons.storefront_outlined, color: AppColors.ink),
            onPressed: _tampilkanInfoKios,
          ),
          PopupMenuButton<String>(
            tooltip: 'Menu',
            icon: const Icon(Icons.more_vert, color: AppColors.ink),
            onSelected: _menuDipilih,
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'info', child: Text('Info kios')),
              PopupMenuItem(value: 'hapus', child: Text('Hapus percakapan')),
            ],
          ),
        ]),
      );

  Widget _avatarHeader() => SizedBox(
        width: 48,
        height: 48,
        child: Stack(clipBehavior: Clip.none, children: [
          Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.sky400, width: 2.5),
            ),
            child: AvatarChat(_penjual, size: 39),
          ),
          Positioned(
            right: -1,
            bottom: -1,
            child: Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                color: _penjual.buka ? const Color(0xFF10B981) : AppColors.muted,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
            ),
          ),
        ]),
      );

  Widget _kartuProduk(ProdukChat p) => Container(
        margin: const EdgeInsets.fromLTRB(12, 10, 12, 0),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.sky200),
        ),
        child: Row(children: [
          RoundedAsset(p.gambar, width: 56, height: 44, radius: 8),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                p.judul,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: sans(14, weight: FontWeight.w600, color: AppColors.ink),
              ),
              const SizedBox(height: 2),
              Text(p.harga, style: sans(16, weight: FontWeight.w800, color: AppColors.primary)),
            ]),
          ),
        ]),
      );

  Widget _daftarPesan() {
    final daftar = _vm.daftarPesan;
    return ListView.builder(
      controller: _gulir,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.symmetric(vertical: 12),
      itemCount: 1 + daftar.length + (_vm.penjualMengetik ? 1 : 0),
      itemBuilder: (context, i) {
        if (i == 0) return const ChipTanggal('Hari ini, Pasar Buku Wilis');
        if (i == daftar.length + 1) return GelembungMengetik(penjual: _penjual);
        final item = daftar[i - 1];
        final lanjutan = i > 1 && daftar[i - 2].dariPengunjung == item.dariPengunjung;
        return item.dariPengunjung
            ? GelembungPengunjung(item, lanjutan: lanjutan)
            : GelembungPenjual(item, penjual: _penjual, lanjutan: lanjutan);
      },
    );
  }
}
