import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/common_widgets.dart';

/// Pilihan kualitas kompresi dan dimensi foto yang dikirim di chat.
enum ResolusiFotoChat {
  tinggi(
    judul: 'Resolusi Tinggi',
    labelSingkat: 'HD',
    deskripsi: 'Detail tajam · maks. 2048 px',
    kualitas: 92,
    dimensiMaks: 2048,
    ikon: Icons.high_quality_rounded,
  ),
  rendah(
    judul: 'Resolusi Rendah',
    labelSingkat: 'Rendah',
    deskripsi: 'Hemat kuota · maks. 720 px',
    kualitas: 45,
    dimensiMaks: 720,
    ikon: Icons.compress_rounded,
  );

  final String judul;
  final String labelSingkat;
  final String deskripsi;
  final int kualitas;
  final double dimensiMaks;
  final IconData ikon;

  const ResolusiFotoChat({
    required this.judul,
    required this.labelSingkat,
    required this.deskripsi,
    required this.kualitas,
    required this.dimensiMaks,
    required this.ikon,
  });

  String get keteranganLengkap =>
      this == ResolusiFotoChat.tinggi ? 'Resolusi Tinggi (HD)' : 'Resolusi Rendah';
}

/// Hasil foto yang dipilih dari kamera atau galeri beserta resolusinya.
class FotoChatTerpilih {
  final XFile berkas;
  final Uint8List bytes;
  final ResolusiFotoChat resolusi;

  const FotoChatTerpilih({
    required this.berkas,
    required this.bytes,
    required this.resolusi,
  });

  String get ukuranLabel {
    final kb = bytes.length / 1024;
    if (kb < 1024) return '${kb.round().clamp(1, 9999)} KB';
    return '${(kb / 1024).toStringAsFixed(1)} MB';
  }
}

/// Representasi pesan chat yang memuat lampiran foto online.
class ChatFotoPesan {
  final String url;
  final String labelResolusi;
  final String caption;

  const ChatFotoPesan({
    required this.url,
    required this.labelResolusi,
    required this.caption,
  });

  String get labelLengkap =>
      labelResolusi.toUpperCase() == 'HD' ? 'Resolusi Tinggi (HD)' : 'Resolusi Rendah';
}

final _polaFotoChat = RegExp(
  r'^\s*(?:📷\s*)?\[Foto(?:\s+(HD|Tinggi|Rendah))?\]\s*(https?://\S+)(?:\r?\n([\s\S]*))?$',
  caseSensitive: false,
);

/// Menyandikan foto chat online ke string `isi` yang kompatibel dengan API pesan.
String encodePesanFotoChat({
  required String url,
  required ResolusiFotoChat resolusi,
  String caption = '',
}) {
  final catatan = caption.trim();
  final header = '[Foto ${resolusi.labelSingkat}] ${url.trim()}';
  return catatan.isEmpty ? header : '$header\n$catatan';
}

/// Mengurai `isi` pesan chat online; mengembalikan `null` bila hanya teks biasa.
ChatFotoPesan? parsePesanFotoChat(String raw) {
  final match = _polaFotoChat.firstMatch(raw);
  if (match == null) return null;
  final tagRaw = (match.group(1) ?? 'HD').trim().toLowerCase();
  final label = tagRaw == 'rendah' ? 'Rendah' : 'HD';
  final url = (match.group(2) ?? '').trim();
  if (url.isEmpty) return null;
  final caption = (match.group(3) ?? '').trim();
  return ChatFotoPesan(url: url, labelResolusi: label, caption: caption);
}

/// Teks ringkas untuk notifikasi push dan daftar percakapan.
String formatRingkasanPesanChat(String raw) {
  final foto = parsePesanFotoChat(raw);
  if (foto == null) return raw;
  final prefix = '📷 Foto ${foto.labelResolusi}';
  return foto.caption.isEmpty ? prefix : '$prefix · ${foto.caption}';
}

/// Menampilkan sheet pemilih resolusi (Tinggi/Rendah) lalu sumber foto (Kamera/Galeri).
Future<FotoChatTerpilih?> pilihFotoChat(
  BuildContext context, {
  ResolusiFotoChat resolusiAwal = ResolusiFotoChat.tinggi,
  ImagePicker? picker,
}) async {
  final pilihan = await showModalBottomSheet<({ImageSource sumber, ResolusiFotoChat resolusi})>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => _LampiranFotoSheet(resolusiAwal: resolusiAwal),
  );
  if (pilihan == null || !context.mounted) return null;

  final imagePicker = picker ?? ImagePicker();
  try {
    final foto = await imagePicker.pickImage(
      source: pilihan.sumber,
      imageQuality: pilihan.resolusi.kualitas,
      maxWidth: pilihan.resolusi.dimensiMaks,
      maxHeight: pilihan.resolusi.dimensiMaks,
    );
    if (foto == null || !context.mounted) return null;
    final bytes = await foto.readAsBytes();
    if (!context.mounted) return null;
    if (bytes.isEmpty) {
      pesan(context, 'File foto kosong. Silakan pilih foto lain.');
      return null;
    }
    return FotoChatTerpilih(berkas: foto, bytes: bytes, resolusi: pilihan.resolusi);
  } on PlatformException catch (error) {
    if (!context.mounted) return null;
    final izinDitolak = error.code.toLowerCase().contains('denied') ||
        error.code.toLowerCase().contains('permission');
    pesan(
      context,
      izinDitolak
          ? 'Izin ditolak. Izinkan akses Kamera/Foto untuk Pasar Buku Wilis di Setelan HP.'
          : 'Foto tidak dapat dibuka: ${error.message ?? error.code}',
    );
    return null;
  } catch (_) {
    if (!context.mounted) return null;
    pesan(context, 'Foto tidak dapat dilampirkan.');
    return null;
  }
}

/// Hasil dari pratinjau kirim foto layar penuh bergaya WhatsApp.
class HasilKirimFotoChat {
  final FotoChatTerpilih foto;
  final String caption;

  const HasilKirimFotoChat({required this.foto, this.caption = ''});
}

/// Membuka layar penuh bergaya WhatsApp untuk meninjau foto sebelum dikirim,
/// lengkap dengan kotak keterangan dan tombol kirim.
Future<HasilKirimFotoChat?> bukaPratinjauKirimFoto(
  BuildContext context, {
  required FotoChatTerpilih foto,
  required String penerima,
  String captionAwal = '',
}) {
  return Navigator.of(context).push<HasilKirimFotoChat>(
    PageRouteBuilder<HasilKirimFotoChat>(
      opaque: true,
      transitionDuration: const Duration(milliseconds: 240),
      reverseTransitionDuration: const Duration(milliseconds: 200),
      pageBuilder: (_, __, ___) => _PratinjauKirimFotoPage(
        foto: foto,
        penerima: penerima,
        captionAwal: captionAwal,
      ),
      transitionsBuilder: (_, anim, __, child) => FadeTransition(
        opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut),
        child: child,
      ),
    ),
  );
}

/// Membuka pratinjau foto layar penuh bergaya WhatsApp (hitam penuh, edge-to-edge,
/// ketuk layar untuk menyembunyikan bar, ketuk dua kali atau cubit untuk zoom).
Future<void> tampilkanFotoPenuh(
  BuildContext context, {
  required Widget image,
  String? pengirim,
  String? waktu,
  String? badge,
  String? caption,
}) {
  return Navigator.of(context).push<void>(
    PageRouteBuilder<void>(
      opaque: true,
      transitionDuration: const Duration(milliseconds: 220),
      reverseTransitionDuration: const Duration(milliseconds: 180),
      pageBuilder: (_, __, ___) => _FotoPenuhPage(
        image: image,
        pengirim: pengirim,
        waktu: waktu,
        badge: badge,
        caption: caption,
      ),
      transitionsBuilder: (_, anim, __, child) => FadeTransition(
        opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut),
        child: child,
      ),
    ),
  );
}

class _PratinjauKirimFotoPage extends StatefulWidget {
  final FotoChatTerpilih foto;
  final String penerima;
  final String captionAwal;

  const _PratinjauKirimFotoPage({
    required this.foto,
    required this.penerima,
    required this.captionAwal,
  });

  @override
  State<_PratinjauKirimFotoPage> createState() => _PratinjauKirimFotoPageState();
}

class _PratinjauKirimFotoPageState extends State<_PratinjauKirimFotoPage> {
  late final TextEditingController _caption = TextEditingController(text: widget.captionAwal);

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  void _kirim() {
    Navigator.of(context).pop(
      HasilKirimFotoChat(foto: widget.foto, caption: _caption.text.trim()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final res = widget.foto.resolusi;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(children: [
        Positioned.fill(
          child: InteractiveViewer(
            minScale: 1.0,
            maxScale: 4.0,
            child: SizedBox.expand(
              child: Image.memory(widget.foto.bytes, fit: BoxFit.contain),
            ),
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: Container(
            padding: EdgeInsets.fromLTRB(8, MediaQuery.paddingOf(context).top + 6, 12, 12),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xB8000000), Color(0x00000000)],
              ),
            ),
            child: Row(children: [
              IconButton(
                tooltip: 'Batal',
                icon: const Icon(Icons.close_rounded, color: Colors.white, size: 26),
                onPressed: () => Navigator.of(context).pop(),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.56),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(res.ikon, size: 16, color: AppColors.sky200),
                  const SizedBox(width: 6),
                  Text(
                    '${res.labelSingkat} · ${widget.foto.ukuranLabel}',
                    style: sans(12, weight: FontWeight.w700, color: Colors.white),
                  ),
                ]),
              ),
            ]),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Container(
            padding: EdgeInsets.fromLTRB(12, 14, 12, MediaQuery.paddingOf(context).bottom + 12),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [Color(0xD6000000), Color(0x70000000), Color(0x00000000)],
              ),
            ),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF1F2730),
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
                    ),
                    child: TextField(
                      controller: _caption,
                      minLines: 1,
                      maxLines: 4,
                      style: sans(14, color: Colors.white),
                      textInputAction: TextInputAction.newline,
                      decoration: InputDecoration(
                        hintText: 'Tambahkan keterangan...',
                        hintStyle: sans(14, color: Colors.white60),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: 48,
                  height: 48,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      shape: const CircleBorder(),
                      padding: EdgeInsets.zero,
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: _kirim,
                    child: const Icon(Icons.send_rounded, size: 22),
                  ),
                ),
              ]),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFF1F2730),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  widget.penerima,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: sans(12, weight: FontWeight.w600, color: Colors.white),
                ),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _FotoPenuhPage extends StatefulWidget {
  final Widget image;
  final String? pengirim;
  final String? waktu;
  final String? badge;
  final String? caption;

  const _FotoPenuhPage({
    required this.image,
    this.pengirim,
    this.waktu,
    this.badge,
    this.caption,
  });

  @override
  State<_FotoPenuhPage> createState() => _FotoPenuhPageState();
}

class _FotoPenuhPageState extends State<_FotoPenuhPage> {
  final TransformationController _transform = TransformationController();
  bool _tampilkanBar = true;
  TapDownDetails? _tapDetail;

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  void _doubleTapZoom() {
    final matrix = _transform.value;
    if (!matrix.isIdentity()) {
      _transform.value = Matrix4.identity();
      return;
    }
    final pos = _tapDetail?.localPosition ?? Offset.zero;
    const scale = 2.4;
    _transform.value = Matrix4.identity()
      ..translateByDouble(-pos.dx * (scale - 1), -pos.dy * (scale - 1), 0, 1)
      ..scaleByDouble(scale, scale, 1, 1);
  }

  @override
  Widget build(BuildContext context) {
    final punyaCaption = widget.caption != null && widget.caption!.trim().isNotEmpty;
    final nama = (widget.pengirim ?? '').trim();
    final jam = (widget.waktu ?? '').trim();
    final lencana = (widget.badge ?? '').trim();

    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTapDown: (d) => _tapDetail = d,
        onTap: () => setState(() => _tampilkanBar = !_tampilkanBar),
        onDoubleTap: _doubleTapZoom,
        child: Stack(children: [
          Positioned.fill(
            child: InteractiveViewer(
              transformationController: _transform,
              minScale: 1.0,
              maxScale: 4.5,
              child: SizedBox.expand(child: widget.image),
            ),
          ),
          if (_tampilkanBar)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: EdgeInsets.fromLTRB(4, MediaQuery.paddingOf(context).top + 4, 12, 14),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xC8000000), Color(0x00000000)],
                  ),
                ),
                child: Row(children: [
                  IconButton(
                    tooltip: 'Kembali',
                    icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                      if (nama.isNotEmpty)
                        Text(
                          nama,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: sans(16, weight: FontWeight.w700, color: Colors.white),
                        ),
                      if (jam.isNotEmpty)
                        Text(
                          jam,
                          style: sans(12, color: Colors.white70),
                        ),
                    ]),
                  ),
                  if (lencana.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
                      ),
                      child: Text(lencana, style: sans(11.5, weight: FontWeight.w600, color: Colors.white)),
                    ),
                ]),
              ),
            ),
          if (_tampilkanBar && punyaCaption)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: EdgeInsets.fromLTRB(18, 22, 18, MediaQuery.paddingOf(context).bottom + 18),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [Color(0xD8000000), Color(0x00000000)],
                  ),
                ),
                child: Text(
                  widget.caption!.trim(),
                  textAlign: TextAlign.center,
                  style: sans(14.5, height: 1.45, color: Colors.white),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}

class _LampiranFotoSheet extends StatefulWidget {
  final ResolusiFotoChat resolusiAwal;
  const _LampiranFotoSheet({required this.resolusiAwal});

  @override
  State<_LampiranFotoSheet> createState() => _LampiranFotoSheetState();
}

class _LampiranFotoSheetState extends State<_LampiranFotoSheet> {
  late ResolusiFotoChat _resolusi = widget.resolusiAwal;

  @override
  Widget build(BuildContext context) {
    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
      child: SafeArea(
        top: false,
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
          ),
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.slate200,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Kirim Foto', style: serif(19, color: AppColors.ink)),
                  const SizedBox(height: 2),
                  Text(
                    'Pilih resolusi dan sumber foto yang ingin dikirim',
                    style: sans(12.5, color: AppColors.muted),
                  ),
                ]),
              ),
              IconButton(
                tooltip: 'Tutup',
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close_rounded, color: AppColors.muted),
              ),
            ]),
            const SizedBox(height: 14),
            Text('KUALITAS RESOLUSI', style: sans(11, weight: FontWeight.w700, color: AppColors.muted)),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(
                child: _KartuResolusi(
                  resolusi: ResolusiFotoChat.tinggi,
                  terpilih: _resolusi == ResolusiFotoChat.tinggi,
                  onTap: () => setState(() => _resolusi = ResolusiFotoChat.tinggi),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _KartuResolusi(
                  resolusi: ResolusiFotoChat.rendah,
                  terpilih: _resolusi == ResolusiFotoChat.rendah,
                  onTap: () => setState(() => _resolusi = ResolusiFotoChat.rendah),
                ),
              ),
            ]),
            const SizedBox(height: 16),
            Text('SUMBER FOTO', style: sans(11, weight: FontWeight.w700, color: AppColors.muted)),
            const SizedBox(height: 6),
            _ItemSumber(
              ikon: Icons.photo_camera_outlined,
              judul: 'Ambil foto dari kamera',
              subjudul: 'Potret langsung sampul atau kondisi buku (${_resolusi.labelSingkat})',
              onTap: () => Navigator.pop(context, (sumber: ImageSource.camera, resolusi: _resolusi)),
            ),
            const SizedBox(height: 6),
            _ItemSumber(
              ikon: Icons.photo_library_outlined,
              judul: 'Pilih dari galeri',
              subjudul: 'Unggah foto tersimpan dengan ${_resolusi.judul.toLowerCase()}',
              onTap: () => Navigator.pop(context, (sumber: ImageSource.gallery, resolusi: _resolusi)),
            ),
          ]),
        ),
      ),
    );
  }
}

class _KartuResolusi extends StatelessWidget {
  final ResolusiFotoChat resolusi;
  final bool terpilih;
  final VoidCallback onTap;

  const _KartuResolusi({
    required this.resolusi,
    required this.terpilih,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: terpilih ? AppColors.sky50 : const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: terpilih ? AppColors.primary : AppColors.slate200,
              width: terpilih ? 1.6 : 1,
            ),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: terpilih ? AppColors.primary : AppColors.sky100,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  resolusi.ikon,
                  size: 18,
                  color: terpilih ? Colors.white : AppColors.primary,
                ),
              ),
              const Spacer(),
              if (terpilih)
                const Icon(Icons.check_circle_rounded, size: 18, color: AppColors.primary)
              else
                const Icon(Icons.radio_button_unchecked_rounded, size: 18, color: AppColors.muted),
            ]),
            const SizedBox(height: 10),
            Text(
              resolusi.judul,
              style: sans(13.5, weight: FontWeight.w700, color: AppColors.ink),
            ),
            const SizedBox(height: 2),
            Text(
              resolusi.deskripsi,
              style: sans(11, color: terpilih ? AppColors.primaryDark : AppColors.muted),
            ),
          ]),
        ),
      ),
    );
  }
}

class _ItemSumber extends StatelessWidget {
  final IconData ikon;
  final String judul;
  final String subjudul;
  final VoidCallback onTap;

  const _ItemSumber({
    required this.ikon,
    required this.judul,
    required this.subjudul,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF8FAFC),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(children: [
            IconBox(icon: ikon),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(judul, style: sans(14.5, weight: FontWeight.w600, color: AppColors.ink)),
                const SizedBox(height: 2),
                Text(subjudul, style: sans(11.5, color: AppColors.muted)),
              ]),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
          ]),
        ),
      ),
    );
  }
}
