import 'package:flutter/material.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../buku/domain/entities/buku.dart';
import '../../../buku/domain/entities/buku_temuan.dart';
import '../../../buku/presentation/pages/detail_buku_page.dart';
import '../../../buku/presentation/pages/toko_saya_page.dart';
import '../../../buku/presentation/widgets/buku_cover.dart';
import '../../../chat/presentation/pages/chat_kios_page.dart';
import '../../domain/entities/buku_populer.dart';
import '../../domain/entities/kios.dart';
import '../viewmodels/denah_viewmodel.dart';
import '../widgets/garis_putus_painter.dart';
import '../widgets/viewer_3d_sheet.dart';

/// Denah & Peta Kios: cari kios, lihat denah, detail kios terpilih, dan fasilitas publik.
class DenahPage extends StatefulWidget {
  final String initialQuery;

  const DenahPage({super.key, this.initialQuery = ''});
  @override
  State<DenahPage> createState() => _DenahPageState();
}

class _DenahPageState extends State<DenahPage> {
  late final TextEditingController _cari;
  late final DenahViewModel _vm;
  late final TransformationController _denahTransform;

  @override
  void initState() {
    super.initState();
    _cari = TextEditingController(text: widget.initialQuery);
    _vm = Injection.get<DenahViewModel>();
    _denahTransform = TransformationController(Matrix4.diagonal3Values(0.12, 0.12, 0.12));
    _vm.clearTerpilih();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _aturUlangZoom();
    });
    _vm.cariKios(widget.initialQuery);
  }

  @override
  void dispose() {
    _cari.dispose();
    _denahTransform.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bawahAman = 110 + MediaQuery.paddingOf(context).bottom;
    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) => Container(
        color: AppColors.pageSoft,
        child: Column(children: [
          const WilisHeader(title: 'Denah & Peta Kios'),
          Expanded(
            child: ListView(
                padding: EdgeInsets.fromLTRB(16, 16, 16, bawahAman),
                children: [
                  _pencarian(),
                  if (_vm.tidakDitemukan)
                    Padding(
                      padding: const EdgeInsets.only(top: 6, left: 4),
                      child: Text(
                          'Kios tidak ditemukan. Coba kode kios atau nama toko.',
                          style: sans(12, color: AppColors.like)),
                    ),
                  const SizedBox(height: 12),
                  _status(),
                  const SizedBox(height: 14),
                  _denah(),
                  const SizedBox(height: 14),
                  _detail(_vm.kiosTerpilih),
                  const SizedBox(height: 24),
                  Text('Fasilitas Publik Pasar Wilis', style: serif(19)),
                  const SizedBox(height: 12),
                  _fasilitas(),
                ]),
          ),
        ]),
      ),
    );
  }

  Widget _pencarian() => Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0D0284C7),
              blurRadius: 16,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: TextField(
          controller: _cari,
          onChanged: _vm.cariKios,
          textInputAction: TextInputAction.search,
          style: sans(15, weight: FontWeight.w500, color: AppColors.ink),
          decoration: InputDecoration(
            hintText: 'Cari kode atau nama kios...',
            hintStyle: sans(14, color: const Color(0xFF94A3B8)),
            prefixIcon: const Padding(
              padding: EdgeInsets.only(left: 8),
              child: Icon(Icons.search_rounded, color: AppColors.primary),
            ),
            suffixIcon: _cari.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Hapus',
                    icon: const Icon(Icons.cancel_rounded, color: AppColors.border),
                    onPressed: () {
                      _cari.clear();
                      _vm.cariKios('');
                    },
                  ),
            filled: true,
            fillColor: AppColors.surfaceCard,
            contentPadding: const EdgeInsets.symmetric(vertical: 15, horizontal: 18),
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(999),
                borderSide: const BorderSide(color: AppColors.outlineSoft)),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(999),
                borderSide: const BorderSide(color: AppColors.outlineSoft)),
            focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(999),
                borderSide:
                    const BorderSide(color: AppColors.primary, width: 1.6)),
          ),
        ),
      );

  Widget _status() {
    final tersedia = _vm.daftarKios.where((k) => k.tersedia).length;
    final buka = _vm.daftarKios.where((k) => k.buka && !k.tersedia).length;
    final menunggu = _vm.daftarKios.where((k) => k.menungguVerifikasi).length;
    return SoftCard(
        radius: 24,
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
            Text('Ketersediaan Stan',
                style: sans(14, weight: FontWeight.w800, color: AppColors.ink)),
            Pill('$tersedia Stan Tersedia',
                background: AppColors.greenSoft,
                foreground: AppColors.green,
                fontSize: 11),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            Container(
                width: 9,
                height: 9,
                decoration: const BoxDecoration(
                    color: Color(0xFF10B981), shape: BoxShape.circle)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '$buka kios buka${menunggu > 0 ? ' • $menunggu menunggu verifikasi' : ''}. Status dimuat dari data terbaru.',
                style: sans(12, color: AppColors.body),
              ),
            ),
          ]),
        ]),
      );
  }

  // ---------- Denah ----------
  Widget _denah() => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: AppColors.outlineSoft),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0B0284C7),
              blurRadius: 16,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const IconBox(icon: Icons.explore_outlined, size: 34),
            const SizedBox(width: 10),
            Expanded(child: Text('Denah Pasar', style: serif(18))),
            _kontrolZoom(),
          ]),
          const SizedBox(height: 12),
          Container(
            height: 252,
            decoration: BoxDecoration(
              color: AppColors.pageSoft,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.outlineSoft),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: InteractiveViewer(
                  transformationController: _denahTransform,
                  constrained: false,
                  minScale: 0.08,
                  maxScale: 3,
                  boundaryMargin: const EdgeInsets.all(120),
                  child: SizedBox(
                    width: 2720,
                    height: 448,
                    child: Stack(children: [
                      Positioned(
                        left: 100,
                        top: 380,
                        width: 2500,
                        height: 22,
                        child: CustomPaint(
                          painter: GarisPutusPainter(),
                          child: Center(
                            child: Text(
                              'Garis Putus Lantai',
                              style: sans(12,
                                  weight: FontWeight.w600,
                                  color: AppColors.muted),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 100,
                        top: 60,
                        width: 78,
                        height: 118,
                        child: GestureDetector(
                          onTap: () => _bukaFasilitas3D('musholla'),
                          child: const _FasilitasDenah(
                            label: 'Musholla\nAl-Ikhlas',
                            highlight: true,
                          ),
                        ),
                      ),
                      Positioned(
                        left: 180,
                        top: 60,
                        width: 60,
                        height: 40,
                        child: GestureDetector(
                          onTap: () => _bukaFasilitas3D('wudhu'),
                          child: const _FasilitasDenah(
                            label: 'Wudhu',
                            highlight: true,
                          ),
                        ),
                      ),
                      Positioned(
                        left: 240,
                        top: 60,
                        width: 60,
                        height: 40,
                        child: GestureDetector(
                          onTap: () => _bukaFasilitas3D('km'),
                          child: const _FasilitasDenah(
                            label: 'KM 1',
                            highlight: true,
                          ),
                        ),
                      ),
                      Positioned(
                        left: 300,
                        top: 60,
                        width: 60,
                        height: 40,
                        child: GestureDetector(
                          onTap: () => _bukaFasilitas3D('km'),
                          child: const _FasilitasDenah(
                            label: 'KM 2',
                            highlight: true,
                          ),
                        ),
                      ),
                      Positioned(
                        left: 2600,
                        top: 380,
                        width: 72,
                        height: 62,
                        child: GestureDetector(
                          onTap: () => _bukaFasilitas3D('kantor'),
                          child: const _FasilitasDenah(
                            label: 'Kantor',
                            highlight: true,
                          ),
                        ),
                      ),
                      for (final posisi in _posisiDenah) _hotspot(posisi),
                    ]),
                  ),
                ),
            ),
          ),
          const SizedBox(height: 7),
          Text('Cubit untuk memperbesar denah; geser & ketuk kios atau fasilitas untuk melihat 3D.',
              style: sans(10.5, color: AppColors.muted)),
          const SizedBox(height: 12),
          Wrap(spacing: 16, runSpacing: 8, children: [
            _legenda('Kios Terpilih', AppColors.primary, AppColors.primary),
            _legenda('Kios Buka', Colors.white, AppColors.sky200),
            _legenda('Stan Tersedia', AppColors.greenSoft, AppColors.green),
            _legenda('Tutup / Tutup sementara', AppColors.slate200, AppColors.slate200),
            _legenda('Fasilitas (3D)', const Color(0xFFE0F7F4), const Color(0xFF5EEAD4)),
          ]),
          const SizedBox(height: 6),
          Text('Ketuk petak dua kali atau tekan "Lihat Model 3D" untuk menjelajahi tampilan 3D.',
              style: sans(10.5, color: AppColors.muted)),
        ]),
      );

  Widget _kontrolZoom() => LiquidGlassBox(
        enableBlur: false,
        radius: 999,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        colors: [
          Colors.white.withValues(alpha: 0.92),
          AppColors.surfaceContainer.withValues(alpha: 0.85),
        ],
        borderColor: AppColors.outlineSoft,
        shadows: const [
          BoxShadow(
            color: Color(0x100284C7),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          _tombolZoom(Icons.zoom_in_rounded, 'Perbesar', () => _zoomBy(0.2)),
          Container(width: 1, height: 18, color: AppColors.outlineSoft),
          _tombolZoom(Icons.zoom_out_rounded, 'Perkecil', () => _zoomBy(-0.2)),
          Container(width: 1, height: 18, color: AppColors.outlineSoft),
          _tombolZoom(Icons.fullscreen_rounded, 'Atur ulang', _aturUlangZoom),
          Container(width: 1, height: 18, color: AppColors.outlineSoft),
          _tombolZoom(
            Icons.view_in_ar_rounded,
            'Lihat Seluruh Pasar 3D',
            () => Viewer3DSheet.showMarket(
              context,
              daftarKios: _vm.daftarKios,
              selectedKode: _vm.kiosTerpilih?.kode ?? '',
            ),
          ),
        ]),
      );

  Widget _tombolZoom(IconData ikon, String tip, VoidCallback aksi) => InkWell(
        onTap: aksi,
        child: Padding(
          padding: const EdgeInsets.all(7),
          child: Icon(ikon,
              size: 20, color: AppColors.primary, semanticLabel: tip),
        ),
      );

  void _zoomBy(double perubahan) {
    final skala = _denahTransform.value.getMaxScaleOnAxis();
    final berikutnya = (skala + perubahan).clamp(0.08, 3.0).toDouble();
    final rasio = berikutnya / skala;
    final lebarViewport = MediaQuery.sizeOf(context).width - 60;
    final xLama = _denahTransform.value.entry(0, 3);
    final yLama = _denahTransform.value.entry(1, 3);
    final xBaru = lebarViewport / 2 - (lebarViewport / 2 - xLama) * rasio;
    final yBaru = 252 / 2 - (252 / 2 - yLama) * rasio;
    _denahTransform.value = _transformasiDenah(berikutnya, xBaru, yBaru);
  }

  void _aturUlangZoom() {
    const skala = 0.55;
    final lebarViewport = MediaQuery.sizeOf(context).width - 60;
    final x = lebarViewport / 2 - 1360 * skala;
    final y = 252 / 2 - 224 * skala;
    _denahTransform.value = _transformasiDenah(skala, x, y);
  }

  Matrix4 _transformasiDenah(double skala, double x, double y) {
    return Matrix4.translationValues(x, y, 0)
      ..multiply(Matrix4.diagonal3Values(skala, skala, skala));
  }

  Widget _hotspot(_DenahSlotPosition posisi) {
    final index = _vm.daftarKios.indexWhere((k) => k.kode == posisi.kode);
    if (index < 0) return const SizedBox.shrink();
    final kios = _vm.daftarKios[index];
    final dipilih = index == _vm.terpilih;
    final warna = dipilih
        ? AppColors.primary
        : kios.tersedia
            ? AppColors.greenSoft
            : kios.menungguVerifikasi
                ? const Color(0xFFFFF4D6)
                : kios.buka
                    ? Colors.white
                    : AppColors.slate200;
    final warnaTeks = dipilih
        ? Colors.white
        : kios.tersedia
            ? AppColors.green
            : kios.menungguVerifikasi
                ? const Color(0xFF9A6700)
                : kios.buka
                    ? AppColors.ink
                    : AppColors.muted;
    final statusLabel = kios.tersedia
        ? 'Tersedia'
        : kios.menungguVerifikasi
            ? 'Menunggu'
            : kios.labelStatus;
    return Positioned(
      left: posisi.x * 2,
      top: posisi.y * 2,
      width: posisi.lebar * 2,
      height: posisi.tinggi * 2,
      child: GestureDetector(
        onTap: () {
          if (dipilih) {
            Viewer3DSheet.showKios(context, kios: kios, index: index);
          } else {
            _vm.setTerpilih(index);
            _cari.text = 'Kios ${kios.kode}';
          }
        },
        child: Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: warna,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: dipilih
                  ? AppColors.primaryDark
                  : kios.tersedia
                      ? AppColors.green
                      : kios.menungguVerifikasi
                          ? AppColors.amber
                          : kios.buka
                              ? AppColors.sky200
                              : AppColors.slate200,
              width: dipilih ? 2.5 : 1,
            ),
          ),
          child: Stack(clipBehavior: Clip.none, children: [
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(kios.kode, maxLines: 1, style: sans(13, weight: FontWeight.w800, color: warnaTeks)),
                  ),
                  const SizedBox(height: 2),
                  Expanded(
                    child: Center(
                      child: Text(
                        kios.tersedia ? 'Tersedia' : kios.nama,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: sans(9, weight: FontWeight.w600, color: warnaTeks),
                      ),
                    ),
                  ),
                ]),
              ),
            ),
            if (dipilih && !kios.menungguVerifikasi)
              Positioned(
                top: -9,
                right: 0,
                child: _badgeStatus(statusLabel),
              ),
          ]),
        ),
      ),
    );
  }

  Widget _badgeStatus(String status) {
    final warnaTitik = switch (status) {
      'Tutup' || 'Tutup sementara' => const Color(0xFFDC2626),
      'Menunggu' => AppColors.amber,
      _ => AppColors.green,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFFFC928),
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [BoxShadow(color: Color(0x220F172A), blurRadius: 3, offset: Offset(0, 1))],
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 7, height: 7, decoration: BoxDecoration(color: warnaTitik, shape: BoxShape.circle)),
        const SizedBox(width: 4),
        Text(status, maxLines: 1, style: sans(9, weight: FontWeight.w800, color: AppColors.ink)),
      ]),
    );
  }

  Widget _legenda(String teks, Color isi, Color garis) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
              color: isi,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: garis)),
        ),
        const SizedBox(width: 6),
        Text(teks, style: sans(11.5, color: AppColors.body)),
      ]);

  void _bukaFasilitas3D(String id) {
    final fac = _vm.fasilitasPublik.firstWhere(
      (f) => f.id3d == id,
      orElse: () => Fasilitas(
        id == 'wudhu'
            ? 'Tempat Air Wudhu'
            : (id == 'km'
                ? 'Kamar Mandi / Toilet'
                : (id == 'kantor' ? 'Kantor Pengelola' : 'Musholla Al-Ikhlas')),
        'Area Pasar Buku Wilis',
        '',
        id,
      ),
    );
    Viewer3DSheet.showFasilitas(context, fasilitas: fac);
  }

  // ---------- Detail kios ----------
  Widget _detail(Kios? kios) {
    if (kios == null) {
      return Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: AppColors.outlineSoft),
        ),
        child: Text(
          'Pilih petak kios pada denah untuk melihat informasi tokonya.',
          style: sans(13, color: AppColors.muted),
        ),
      );
    }
    final k = kios;
    final idx = _vm.terpilih!;
    if (k.menungguVerifikasi) {
      return Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: AppColors.amber, width: 1.5),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0C0284C7),
              blurRadius: 18,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Pill('Kios ${k.kode}', background: AppColors.primary, foreground: Colors.white, fontSize: 12, letterSpacing: 0),
            const SizedBox(width: 8),
            const Pill('Menunggu verifikasi', background: Color(0xFFFFF4D6), foreground: Color(0xFF9A6700), fontSize: 11, letterSpacing: 0),
          ]),
          const SizedBox(height: 12),
          Text('Pengajuan kios sedang diproses', style: serif(20)),
          const SizedBox(height: 6),
          Text('Kios ini belum tersedia untuk didaftarkan. Informasi toko akan tampil setelah admin menyetujui pengajuan.', style: sans(13, color: AppColors.muted, height: 1.45)),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton.icon(
              onPressed: () => Viewer3DSheet.showKios(context, kios: k, index: idx),
              icon: const Icon(Icons.view_in_ar_outlined, size: 19),
              label: const Text('Lihat Model 3D Stan'),
            ),
          ),
        ]),
      );
    }
    if (k.tersedia) {
      return Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: AppColors.green, width: 1.5),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0C0284C7),
              blurRadius: 18,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Pill('Kios ${k.kode}', background: AppColors.primary, foreground: Colors.white, fontSize: 12, letterSpacing: 0),
            const SizedBox(width: 8),
            const Pill('Tersedia untuk didaftarkan', background: AppColors.greenSoft, foreground: AppColors.green, fontSize: 11, letterSpacing: 0),
          ]),
          const SizedBox(height: 12),
          Text('Stan ini belum memiliki toko', style: serif(20)),
          const SizedBox(height: 6),
          Text('Pengunjung dapat mengajukan nomor ${k.kode} melalui Akun → Toko Saya.', style: sans(13, color: AppColors.muted, height: 1.45)),
          const SizedBox(height: 14),
          PrimaryButton(
            text: 'Lihat Model 3D Stan',
            icon: Icons.view_in_ar_outlined,
            onPressed: () => Viewer3DSheet.showKios(context, kios: k, index: idx),
          ),
        ]),
      );
    }
    final tersimpan = _vm.isDisimpan(k.kode);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.sky200, width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x120284C7),
            blurRadius: 20,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Pill('Kios ${k.kode}',
                    background: AppColors.primary,
                    foreground: Colors.white,
                    fontSize: 12,
                    letterSpacing: 0),
                Pill(
                  k.labelStatus,
                  icon: Icons.schedule,
                  background: k.buka ? AppColors.greenSoft : const Color(0xFFFEE2E2),
                  foreground: k.buka ? AppColors.green : const Color(0xFFB91C1C),
                  fontSize: 11.5,
                  letterSpacing: 0,
                ),
              ],
            ),
          ),
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              color: AppColors.surfaceContainer,
              shape: BoxShape.circle,
            ),
            child: IconButton(
              padding: EdgeInsets.zero,
              tooltip: tersimpan ? 'Hapus dari tersimpan' : 'Simpan kios',
              visualDensity: VisualDensity.compact,
              icon: Icon(tersimpan ? Icons.bookmark : Icons.bookmark_border,
                  size: 19,
                  color: tersimpan ? AppColors.primary : AppColors.muted),
              onPressed: () {
                final nowSaved = !tersimpan;
                _vm.toggleSimpan(k.kode);
                pesan(
                  context,
                  nowSaved
                      ? 'Kios ${k.kode} disimpan ke Daftar Tersimpan.'
                      : 'Kios ${k.kode} dihapus dari Daftar Tersimpan.',
                );
              },
            ),
          ),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppColors.sky100,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.sky200, width: 1.5),
            ),
            clipBehavior: Clip.antiAlias,
            child: k.avatar != null && k.avatar!.isNotEmpty
                ? Image.network(
                    k.avatar!,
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
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(k.nama, style: serif(24, height: 1.2)),
              const SizedBox(height: 6),
              Row(children: [
                const Icon(Icons.person_outline, size: 18, color: AppColors.primary),
                const SizedBox(width: 6),
                Expanded(child: Text(k.pemilik, style: sans(12.5, color: AppColors.body, height: 1.4))),
              ]),
              if (k.rentangJam != null) ...[
                const SizedBox(height: 4),
                Row(children: [
                  const Icon(Icons.schedule, size: 18, color: AppColors.primary),
                  const SizedBox(width: 6),
                  Expanded(child: Text('Jam buka ${k.rentangJam} WIB', style: sans(12.5, color: AppColors.body, height: 1.4))),
                ]),
              ],
            ]),
          ),
        ]),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainer.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.outlineSoft),
          ),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              'KOLEKSI SPESIALISASI KIOS',
              style: sans(10.5,
                  weight: FontWeight.w800,
                  color: AppColors.primaryDark,
                  letterSpacing: 0.8),
            ),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final s in k.spesialisasi)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceCard,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: AppColors.outlineSoft),
                  ),
                  child: Text(s,
                      style: sans(12.5,
                          weight: FontWeight.w600, color: AppColors.ink)),
                ),
            ]),
            const SizedBox(height: 10),
            const Divider(height: 1, color: AppColors.outlineSoft),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                  child: Text('Jumlah Arsip Terdata :',
                      style: sans(12.5, color: AppColors.muted))),
              Text(
                  _vm.memuatBukuKios
                      ? 'Memuat...'
                      : _vm.errorBukuKios != null
                          ? k.jumlahArsip
                          : '${_vm.bukuKios.length} Koleksi',
                  style: sans(15,
                      weight: FontWeight.w800, color: AppColors.primary)),
            ]),
          ]),
        ),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(child: Text('Semua Buku di Kios', style: serif(16))),
          Text(
              _vm.memuatBukuKios
                  ? 'Memuat...'
                  : _vm.errorBukuKios != null
                      ? ''
                      : '${_vm.bukuKios.length} buku',
              style: sans(11, weight: FontWeight.w600, color: AppColors.muted)),
        ]),
        const SizedBox(height: 10),
        _katalogBukuKios(),
        if (!k.tersedia && !k.menungguVerifikasi) ...[
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primaryDark,
                backgroundColor: AppColors.surfaceLow,
                side: const BorderSide(color: AppColors.sky200, width: 1.3),
                shape: const StadiumBorder(),
              ),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => TokoSayaPage(
                  hanyaLihat: true,
                  kios: {
                    'id': k.kode,
                    'nama': k.nama,
                    'pemilik': k.pemilik,
                    'status': k.menungguVerifikasi ? 'pending' : 'buka',
                    'status_operasional': k.statusOperasional,
                    'jam_operasional': k.jamOperasional,
                    'foto_toko_url': k.avatar,
                    'spesialisasi': k.spesialisasi,
                  },
                ),
              )),
              icon: const Icon(Icons.store_outlined, size: 18),
              label: Text(
                'Lihat Profil Toko',
                style: sans(13.5,
                    weight: FontWeight.w700, color: AppColors.primaryDark),
              ),
            ),
          ),
        ],
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primaryDark,
              backgroundColor: AppColors.surfaceContainer.withValues(alpha: 0.7),
              side: const BorderSide(color: AppColors.sky200, width: 1.3),
              shape: const StadiumBorder(),
            ),
            onPressed: () =>
                Viewer3DSheet.showKios(context, kios: k, index: idx),
            icon: const Icon(Icons.view_in_ar_outlined, size: 19),
            label: Text('Lihat Model 3D Kios',
                style: sans(14.5,
                    weight: FontWeight.w700, color: AppColors.primaryDark)),
          ),
        ),
        const SizedBox(height: 10),
        PrimaryButton(
          text: 'Hubungi Penjual',
          icon: Icons.chat_bubble_outline,
          onPressed: () => ChatKiosPage.buka(context, kios: k),
        ),
      ]),
    );
  }

  Widget _katalogBukuKios() {
    if (_vm.memuatBukuKios) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_vm.errorBukuKios != null) {
      return Text(_vm.errorBukuKios!,
          style: sans(12, color: AppColors.muted));
    }
    if (_vm.bukuKios.isEmpty) {
      return Text('Belum ada buku yang terdaftar di kios ini.',
          style: sans(12, color: AppColors.muted));
    }
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (final buku in _vm.bukuKios) _kartuBuku(buku),
      ]),
    );
  }

  BukuTemuan _ubahKeBukuTemuan(Buku buku, Kios kios) {
    final kategori = buku.kategori.toLowerCase();
    final gambar = kategori.contains('komik')
        ? 'assets/images/kategori_5.png'
        : kategori.contains('novel') || kategori.contains('sastra')
            ? 'assets/images/cover_bumi.png'
            : kategori.contains('agama')
                ? 'assets/images/kategori_6.png'
                : kategori.contains('kamus') || kategori.contains('bahasa')
                    ? 'assets/images/kategori_4.png'
                    : 'assets/images/kategori_8.png';
    return BukuTemuan(
      gambar: gambar,
      gambarUrl: buku.coverUrl,
      galeri: [
        if (buku.coverUrl?.trim().isNotEmpty == true) buku.coverUrl!,
        ...buku.fotoTambahanUrls,
      ],
      info: buku.jumlah > 0 ? 'Stok ${buku.jumlah} tersedia' : 'Stok habis',
      stokTersedia: buku.jumlah > 0 ? '${formatRibuan(buku.jumlah)} Buku' : 'Stok habis',
      judul: buku.judul,
      penulis: buku.penulis,
      harga: buku.harga > 0
          ? 'Rp ${formatRibuan(buku.harga)}'
          : 'Tanyakan harga di kios',
      kios: kios.kode,
      kategori: buku.kategori,
      penerbit: buku.penerbit ?? 'Tidak dicantumkan',
      tahunTerbit: buku.tahunTerbit ?? 'Tidak dicantumkan',
      jumlahHalaman: buku.jumlahHalaman == null
          ? 'Tidak dicantumkan'
          : '${buku.jumlahHalaman} halaman',
      kondisi: buku.kondisiFisik ?? 'Tidak dicantumkan',
      namaToko: kios.nama,
      pemilikToko: kios.pemilik,
      lokasiToko: 'Kios ${kios.kode}',
      jamBuka: kios.rentangJam ?? 'Tidak dicantumkan',
      ringkasan: buku.deskripsi ?? 'Tidak dicantumkan',
      fotoTokoUrl: kios.avatar,
    );
  }

  void _bukaDetailBuku(Buku buku) {
    final kios = _vm.kiosTerpilih!;
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => DetailBukuPage(
        buku: _ubahKeBukuTemuan(buku, kios),
        rekomendasi: _vm.bukuKios
            .where((item) => item.id != buku.id)
            .map((item) => _ubahKeBukuTemuan(item, kios))
            .toList(),
      ),
    ));
  }

  Widget _kartuBuku(Buku buku) => Padding(
        padding: const EdgeInsets.only(right: 10),
        child: Material(
          color: AppColors.surfaceLow,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: AppColors.outlineSoft),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => _bukaDetailBuku(buku),
            child: Container(
              width: 114,
              padding: const EdgeInsets.all(6),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 102,
                    height: 108,
                    child: BukuCover(
                      source: buku.coverUrl ?? '',
                      fallbackAsset: 'assets/images/kategori_8.png',
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(buku.judul, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: sans(12, weight: FontWeight.w700, color: AppColors.ink)),
                Text(buku.penulis, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: sans(10.5, color: AppColors.muted)),
                const SizedBox(height: 3),
                Text('Rp ${formatRibuan(buku.harga)}', maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: sans(10.5, weight: FontWeight.w700, color: AppColors.primaryDark)),
                Text(buku.jumlah > 0 ? 'Stok: ${buku.jumlah}' : 'Stok habis',
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: sans(9.5, color: buku.jumlah > 0 ? AppColors.green : AppColors.like)),
              ]),
            ),
          ),
        ),
      );

  // ---------- Fasilitas ----------
  Widget _fasilitas() {
    IconData? iconFor(Fasilitas f) {
      final n = f.nama.toLowerCase();
      if (n.contains('parkir')) return null;
      if (n.contains('musholla')) return Icons.mosque_outlined;
      if (n.contains('wudhu')) return Icons.water_drop_outlined;
      if (n.contains('kamar mandi') || n.contains('toilet')) return Icons.wc;
      if (n.contains('kantor')) return Icons.apartment_outlined;
      return Icons.place_outlined;
    }

    return LayoutBuilder(builder: (context, c) {
      final lebar = (c.maxWidth - 12) / 2;
      return Wrap(spacing: 12, runSpacing: 12, children: [
        for (final f in _vm.fasilitasPublik)
          SizedBox(
            width: lebar,
            child: Material(
              color: AppColors.surfaceCard,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
                side: const BorderSide(color: AppColors.outlineSoft),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => Viewer3DSheet.showFasilitas(context, fasilitas: f),
                child: Padding(
                  padding: const EdgeInsets.all(13),
                  child: Row(children: [
                    iconFor(f) == null
                        ? const IconBox(letter: 'P', size: 42)
                        : IconBox(icon: iconFor(f), size: 42),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(f.nama,
                                style: sans(13,
                                    weight: FontWeight.w700, color: AppColors.ink)),
                            const SizedBox(height: 2),
                            Text(f.lokasi,
                                style: sans(10.5,
                                    color: AppColors.muted, height: 1.25)),
                            const SizedBox(height: 6),
                            const Pill(
                              'Lihat 3D',
                              background: Color(0xFFE0F7F4),
                              foreground: Color(0xFF0D9488),
                              fontSize: 9.5,
                              letterSpacing: 0,
                            ),
                          ]),
                    ),
                  ]),
                ),
              ),
            ),
          ),
      ]);
    });
  }
}

class _DenahSlotPosition {
  final String kode;
  final double x;
  final double y;
  final double lebar;
  final double tinggi;

  const _DenahSlotPosition(this.kode, this.x, this.y, this.lebar, this.tinggi);
}

class _FasilitasDenah extends StatelessWidget {
  final String label;
  final bool highlight;
  const _FasilitasDenah({required this.label, this.highlight = false});

  @override
  Widget build(BuildContext context) => Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 2),
        decoration: BoxDecoration(
          color: highlight ? const Color(0xFFE0F7F4) : Colors.white,
          border: Border.all(
            color: highlight ? const Color(0xFF5EEAD4) : AppColors.slate200,
            width: 1.2,
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: sans(10,
                weight: FontWeight.w700,
                color: highlight ? const Color(0xFF0F766E) : AppColors.body),
          ),
        ),
      );
}

final List<_DenahSlotPosition> _posisiDenah = [
  const _DenahSlotPosition('A-02', 50, 90, 30, 50),
  const _DenahSlotPosition('A-01', 50, 140, 30, 50),
  const _DenahSlotPosition('A-03', 110, 90, 30, 60),
  const _DenahSlotPosition('A-21', 141, 90, 49, 30),
  const _DenahSlotPosition('A-20', 190, 90, 49, 30),
  const _DenahSlotPosition('A-04', 141, 120, 49, 30),
  const _DenahSlotPosition('A-05', 190, 120, 49, 30),
  const _DenahSlotPosition('A-19', 271, 90, 49, 30),
  const _DenahSlotPosition('A-18', 320, 90, 50, 30),
  const _DenahSlotPosition('A-17', 370, 90, 50, 30),
  const _DenahSlotPosition('A-06', 271, 120, 49, 30),
  const _DenahSlotPosition('A-07', 320, 120, 50, 30),
  const _DenahSlotPosition('A-08', 370, 120, 50, 30),
  const _DenahSlotPosition('A-16', 451, 90, 49, 30),
  const _DenahSlotPosition('A-15', 500, 90, 50, 30),
  const _DenahSlotPosition('A-14', 550, 90, 50, 30),
  const _DenahSlotPosition('A-13', 600, 90, 50, 30),
  const _DenahSlotPosition('A-09', 451, 120, 49, 30),
  const _DenahSlotPosition('A-10', 500, 120, 50, 30),
  const _DenahSlotPosition('A-11', 550, 120, 50, 30),
  const _DenahSlotPosition('A-12', 600, 120, 50, 30),
  const _DenahSlotPosition('B-23', 711, 90, 49, 30),
  const _DenahSlotPosition('B-22', 761, 90, 49, 30),
  const _DenahSlotPosition('B-21', 811, 90, 49, 30),
  const _DenahSlotPosition('B-20', 861, 90, 49, 30),
  const _DenahSlotPosition('B-01', 711, 120, 49, 30),
  const _DenahSlotPosition('B-02', 761, 120, 49, 30),
  const _DenahSlotPosition('B-03', 811, 120, 49, 30),
  const _DenahSlotPosition('B-04', 861, 120, 49, 30),
  const _DenahSlotPosition('B-19', 941, 90, 49, 30),
  const _DenahSlotPosition('B-18', 991, 90, 49, 30),
  const _DenahSlotPosition('B-17', 1041, 90, 49, 30),
  const _DenahSlotPosition('B-05', 941, 120, 49, 30),
  const _DenahSlotPosition('B-06', 991, 120, 49, 30),
  const _DenahSlotPosition('B-07', 1041, 120, 49, 30),
  const _DenahSlotPosition('B-16', 1121, 90, 49, 30),
  const _DenahSlotPosition('B-15', 1171, 90, 49, 30),
  const _DenahSlotPosition('B-14', 1221, 90, 49, 30),
  const _DenahSlotPosition('B-08', 1121, 120, 49, 30),
  const _DenahSlotPosition('B-09', 1171, 120, 49, 30),
  const _DenahSlotPosition('B-10', 1221, 120, 49, 30),
  const _DenahSlotPosition('B-13', 1300, 50, 30, 40),
  const _DenahSlotPosition('B-12', 1300, 90, 30, 50),
  const _DenahSlotPosition('B-11', 1300, 140, 30, 50),
  for (var i = 0; i < 22; i++)
    _DenahSlotPosition("C-${(i + 1).toString().padLeft(2, '0')}", 181 + i * 50.9, 30, 50.9, 30),
];
