import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../chat/presentation/pages/chat_kios_page.dart';
import '../../domain/entities/buku_populer.dart';
import '../../domain/entities/kios.dart';
import 'viewer_3d_canvas.dart';

/// Modal bottom sheet interaktif untuk melihat model 3D kios atau fasilitas pasar.
class Viewer3DSheet extends StatelessWidget {
  final String tag;
  final String badgeLabel;
  final Color badgeColor;
  final String statusLabel;
  final Color statusBg;
  final Color statusFg;
  final String title;
  final String subtitle;
  final String description;
  final String sectionTitle;
  final List<String> chips;
  final String footerLabel;
  final String footerValue;
  final String ctaText;
  final IconData ctaIcon;
  final VoidCallback onCtaPressed;
  final Map<String, dynamic> modelConfig;

  const Viewer3DSheet({
    super.key,
    required this.tag,
    required this.badgeLabel,
    required this.badgeColor,
    required this.statusLabel,
    required this.statusBg,
    required this.statusFg,
    required this.title,
    required this.subtitle,
    required this.description,
    required this.sectionTitle,
    required this.chips,
    required this.footerLabel,
    required this.footerValue,
    required this.ctaText,
    required this.ctaIcon,
    required this.onCtaPressed,
    required this.modelConfig,
  });

  static Future<void> showKios(
    BuildContext context, {
    required Kios kios,
    required int index,
  }) {
    final statusLabel = kios.menungguVerifikasi
        ? 'Menunggu Verifikasi'
        : (kios.tersedia ? 'Stan Tersedia' : kios.labelStatus);
    final statusBg = kios.menungguVerifikasi
        ? const Color(0xFFFFF4D6)
        : (kios.tersedia || kios.buka
            ? AppColors.greenSoft
            : const Color(0xFFFEE2E2));
    final statusFg = kios.menungguVerifikasi
        ? const Color(0xFF9A6700)
        : (kios.tersedia || kios.buka
            ? AppColors.green
            : const Color(0xFFB91C1C));

    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Viewer3DSheet(
        tag: '3D • Kios ${kios.kode}',
        badgeLabel: 'Kios ${kios.kode}',
        badgeColor: AppColors.primary,
        statusLabel: statusLabel,
        statusBg: statusBg,
        statusFg: statusFg,
        title: kios.nama,
        subtitle: kios.pemilik,
        description: kios.tersedia
            ? 'Stan ini siap didaftarkan oleh pedagang baru melalui menu Akun → Toko Saya.'
            : 'Putar dan perbesar tampilan 3D untuk melihat rak buku, meja depan, serta fasad kios.',
        sectionTitle: 'KOLEKSI SPESIALISASI KIOS',
        chips: kios.spesialisasi.isEmpty
            ? const ['Stan Siap Ditempati']
            : kios.spesialisasi,
        footerLabel: 'Jumlah Arsip Terdata :',
        footerValue: kios.jumlahArsip,
        ctaText: kios.tersedia ? 'Tutup & Lihat di Denah' : 'Hubungi Penjual',
        ctaIcon: kios.tersedia ? Icons.map_outlined : Icons.chat_bubble_outline,
        onCtaPressed: () {
          Navigator.pop(ctx);
          if (!kios.tersedia) {
            ChatKiosPage.buka(context, kios: kios);
          }
        },
        modelConfig: {
          'type': 'kiosk',
          'code': kios.kode,
          'name': kios.nama,
          'open': kios.buka,
          'tersedia': kios.tersedia,
          'idx': index,
        },
      ),
    );
  }

  static Future<void> showMarket(
    BuildContext context, {
    required List<Kios> daftarKios,
    required String selectedKode,
  }) {
    final bukaCount = daftarKios.where((k) => k.buka && !k.tersedia).length;
    final tersediaCount = daftarKios.where((k) => k.tersedia).length;
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Viewer3DSheet(
        tag: '3D • Seluruh Pasar (${daftarKios.length} Kios)',
        badgeLabel: 'Seluruh Kios 3D',
        badgeColor: AppColors.primary,
        statusLabel: '$bukaCount Buka • $tersediaCount Tersedia',
        statusBg: AppColors.greenSoft,
        statusFg: AppColors.green,
        title: 'Pasar Buku Wilis 3D',
        subtitle: '66 Kios + Musholla, Tempat Wudhu, Kamar Mandi & Kantor',
        description:
            'Geser untuk memutar seluruh kawasan pasar, cubit untuk memperbesar, dan ketuk petak kios atau fasilitas mana pun di model 3D untuk melihat detail interiornya.',
        sectionTitle: 'AREA YANG TERMASUK DI MODEL 3D',
        chips: const [
          'Blok A (A-01 s/d A-21)',
          'Blok B (B-01 s/d B-23)',
          'Blok C (C-01 s/d C-22)',
          'Musholla Al-Ikhlas',
          'Tempat Air Wudhu',
          'Kamar Mandi (KM 1 & 2)',
          'Kantor Pengelola',
        ],
        footerLabel: 'Kios Sedang Dipilih :',
        footerValue: 'Kios $selectedKode',
        ctaText: 'Tutup & Kembali ke Denah',
        ctaIcon: Icons.map_outlined,
        onCtaPressed: () => Navigator.pop(ctx),
        modelConfig: {
          'type': 'market',
          'selectedCode': selectedKode,
          'kiosks': [
            for (final k in daftarKios)
              {
                'code': k.kode,
                'name': k.nama,
                'open': k.buka,
                'tersedia': k.tersedia,
              },
          ],
        },
      ),
    );
  }

  static Future<void> showFasilitas(
    BuildContext context, {
    required Fasilitas fasilitas,
  }) {
    final id = fasilitas.id3d.isNotEmpty
        ? fasilitas.id3d
        : _inferFacilityId(fasilitas.nama);

    final chips = switch (id) {
      'musholla' => const [
          'Karpet Sajadah Hijau',
          'Pintu Kaligrafi',
          'Roster Kaca Berlian',
          'Koleksi Al-Qur\'an',
        ],
      'wudhu' => const [
          '4 Keran Chrome Aktif',
          'Saluran Grating Stainless',
          'Pijakan Kaki Anti-Selip',
          'Rak Sandal & Handuk',
        ],
      'km' => const [
          '2 Bilik (KM 1 & KM 2)',
          'Bak Mandi & Gayung',
          'Kloset Bersih',
          'Wastafel + Cermin',
        ],
      'kantor' => const [
          'Informasi Pengunjung',
          'Administrasi Kios',
          'Taman Paving Block',
        ],
      _ => const [
          'Parkir Motor Berkanopi',
          'Paving Block Rapi',
          'Akses Langsung Lorong',
        ],
    };

    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Viewer3DSheet(
        tag: '3D • ${fasilitas.nama}',
        badgeLabel: 'Fasilitas Pasar',
        badgeColor: const Color(0xFF0D9488),
        statusLabel: 'Tersedia untuk Pengunjung',
        statusBg: AppColors.greenSoft,
        statusFg: AppColors.green,
        title: fasilitas.nama,
        subtitle: fasilitas.lokasi,
        description: fasilitas.deskripsi.isNotEmpty
            ? fasilitas.deskripsi
            : 'Tampilan 3D interaktif fasilitas umum Pasar Buku Wilis.',
        sectionTitle: 'FASILITAS & KELENGKAPAN AREA',
        chips: chips,
        footerLabel: 'Lokasi Area :',
        footerValue: fasilitas.lokasi,
        ctaText: 'Tutup & Lihat di Denah',
        ctaIcon: Icons.map_outlined,
        onCtaPressed: () => Navigator.pop(ctx),
        modelConfig: {
          'type': id,
          'code': fasilitas.nama,
          'name': fasilitas.nama,
          'open': true,
          'tersedia': false,
          'idx': 0,
        },
      ),
    );
  }

  static String _inferFacilityId(String nama) {
    final n = nama.toLowerCase();
    if (n.contains('musholla')) return 'musholla';
    if (n.contains('wudhu')) return 'wudhu';
    if (n.contains('kamar mandi') || n.contains('toilet') || n.contains('wc')) {
      return 'km';
    }
    if (n.contains('kantor')) return 'kantor';
    return 'parkir';
  }

  @override
  Widget build(BuildContext context) {
    final maxH = MediaQuery.of(context).size.height * 0.9;
    return Container(
      constraints: BoxConstraints(maxHeight: maxH),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            child: SizedBox(
              height: 300,
              width: double.infinity,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Viewer3DCanvas(modelConfig: modelConfig),
                  ),
                  Positioned(
                    top: 12,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: AppColors.sky200),
                      ),
                      child: Text(
                        tag,
                        style: sans(12,
                            weight: FontWeight.w700, color: AppColors.primary),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Material(
                      color: Colors.white.withValues(alpha: 0.94),
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => Navigator.pop(context),
                        child: const Padding(
                          padding: EdgeInsets.all(8),
                          child: Icon(Icons.close,
                              size: 20, color: AppColors.ink),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                18,
                16,
                18,
                18 + MediaQuery.of(context).padding.bottom,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      Pill(
                        badgeLabel,
                        background: badgeColor,
                        foreground: Colors.white,
                        fontSize: 12,
                        letterSpacing: 0,
                      ),
                      Pill(
                        statusLabel,
                        background: statusBg,
                        foreground: statusFg,
                        fontSize: 11.5,
                        letterSpacing: 0,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(title, style: serif(22, height: 1.2)),
                  const SizedBox(height: 4),
                  Text(subtitle,
                      style: sans(13, color: AppColors.muted, height: 1.4)),
                  const SizedBox(height: 8),
                  Text(description,
                      style: sans(12.5, color: AppColors.body, height: 1.45)),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.sky50,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.sky200),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          sectionTitle,
                          style: sans(10.5,
                              weight: FontWeight.w800,
                              color: AppColors.primaryDark,
                              letterSpacing: 0.7),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 7,
                          runSpacing: 7,
                          children: [
                            for (final c in chips)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: AppColors.sky200),
                                ),
                                child: Text(c,
                                    style: sans(12,
                                        weight: FontWeight.w500,
                                        color: AppColors.ink)),
                              ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        const Divider(height: 1, color: AppColors.sky200),
                        const SizedBox(height: 9),
                        Row(
                          children: [
                            Expanded(
                              child: Text(footerLabel,
                                  style: sans(12, color: AppColors.muted)),
                            ),
                            Flexible(
                              child: Text(
                                footerValue,
                                textAlign: TextAlign.right,
                                style: sans(13,
                                    weight: FontWeight.w800,
                                    color: AppColors.primary),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  PrimaryButton(
                    text: ctaText,
                    icon: ctaIcon,
                    onPressed: onCtaPressed,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
