import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';

/// Menampilkan pop-up notifikasi forum bergaya Liquid Glass iOS 27.2.1.
/// Ukuran bar menyesuaikan panjang isi: teks pendek tampil sebagai kapsul
/// ramping, sedangkan teks panjang tetap ringkas 1 baris dengan elipsis (...).
/// Mengembalikan `true` jika pengguna mengetuk banner atau tombol "Lihat".
Future<bool> showNotifikasiPopup(
  BuildContext context, {
  required String nama,
  required String isi,
  required String waktu,
  String? stan,
  String? fotoUrl,
}) async {
  final lihat = await showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Tutup notifikasi',
    barrierColor: Colors.transparent,
    transitionDuration: const Duration(milliseconds: 420),
    transitionBuilder: (_, animasi, __, child) {
      final springIn = CurvedAnimation(
        parent: animasi,
        curve: const Cubic(0.16, 1.0, 0.3, 1.0),
        reverseCurve: Curves.easeInCubic,
      );
      final fade = CurvedAnimation(
        parent: animasi,
        curve: Curves.easeOut,
        reverseCurve: Curves.easeIn,
      );
      return Stack(children: [
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: fade,
              builder: (_, __) {
                final t = fade.value;
                return BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 10 * t, sigmaY: 10 * t),
                  child: ColoredBox(
                    color: AppColors.ink.withValues(alpha: 0.14 * t),
                  ),
                );
              },
            ),
          ),
        ),
        FadeTransition(
          opacity: fade,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, -0.16),
              end: Offset.zero,
            ).animate(springIn),
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.86, end: 1.0).animate(springIn),
              alignment: Alignment.topCenter,
              child: child,
            ),
          ),
        ),
      ]);
    },
    pageBuilder: (ctx, _, __) => SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
          child: Dismissible(
            key: const ValueKey('forum_ios_notifikasi_banner'),
            direction: DismissDirection.up,
            onDismissed: (_) => Navigator.of(ctx).pop(false),
            child: _ForumIosLiquidBar(
              nama: nama,
              isi: isi,
              waktu: waktu,
              stan: stan,
              fotoUrl: fotoUrl,
              onDismiss: () => Navigator.of(ctx).pop(false),
              onOpen: () => Navigator.of(ctx).pop(true),
            ),
          ),
        ),
      ),
    ),
  );
  return lihat ?? false;
}

class _ForumIosLiquidBar extends StatelessWidget {
  final String nama;
  final String isi;
  final String waktu;
  final String? stan;
  final String? fotoUrl;
  final VoidCallback onDismiss;
  final VoidCallback onOpen;

  const _ForumIosLiquidBar({
    required this.nama,
    required this.isi,
    required this.waktu,
    required this.onDismiss,
    required this.onOpen,
    this.stan,
    this.fotoUrl,
  });

  @override
  Widget build(BuildContext context) {
    final screenW = MediaQuery.sizeOf(context).width;
    final maxW = math.min(screenW - 24, 364.0);
    final ringkas = isi.replaceAll(RegExp(r'\s+'), ' ').trim();
    final stanText = stan?.trim();

    return Material(
      type: MaterialType.transparency,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxW),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryDark.withValues(alpha: 0.16),
                blurRadius: 28,
                spreadRadius: -2,
                offset: const Offset(0, 12),
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
              child: InkWell(
                onTap: onOpen,
                borderRadius: BorderRadius.circular(28),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(10, 9, 10, 9),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.white.withValues(alpha: 0.92),
                        AppColors.sky50.withValues(alpha: 0.88),
                      ],
                    ),
                    border: Border.all(
                      color: AppColors.sky200.withValues(alpha: 0.95),
                      width: 1.15,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      _AvatarNotif(nama: nama, fotoUrl: fotoUrl),
                      const SizedBox(width: 9),
                      Flexible(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: const BoxDecoration(
                                    color: AppColors.primary,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Flexible(
                                  child: Text(
                                    nama,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: sans(12.5, weight: FontWeight.w700, color: AppColors.ink),
                                  ),
                                ),
                                if (stanText != null && stanText.isNotEmpty) ...[
                                  const SizedBox(width: 5),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                    decoration: BoxDecoration(
                                      color: AppColors.sky100,
                                      borderRadius: BorderRadius.circular(7),
                                    ),
                                    child: Text(
                                      stanText,
                                      style: sans(9.5, weight: FontWeight.w700, color: AppColors.primaryDark),
                                    ),
                                  ),
                                ],
                                const SizedBox(width: 5),
                                Text(
                                  waktu,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: sans(10.5, weight: FontWeight.w500, color: AppColors.muted),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              ringkas,
                              maxLines: 1,
                              softWrap: false,
                              overflow: TextOverflow.ellipsis,
                              style: sans(12.5, weight: FontWeight.w500, color: AppColors.body),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 9),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          gradient: const LinearGradient(
                            colors: [AppColors.primary, AppColors.primaryDark],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.25),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: onOpen,
                            customBorder: const StadiumBorder(),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                              child: Text(
                                'Lihat',
                                style: sans(11.5, weight: FontWeight.w700, color: Colors.white),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 5),
                      Tooltip(
                        message: 'Abaikan',
                        child: GestureDetector(
                          onTap: onDismiss,
                          behavior: HitTestBehavior.opaque,
                          child: Container(
                            width: 25,
                            height: 25,
                            decoration: BoxDecoration(
                              color: AppColors.sky100.withValues(alpha: 0.8),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.close_rounded,
                              size: 14,
                              color: AppColors.primaryDark,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AvatarNotif extends StatelessWidget {
  final String nama;
  final String? fotoUrl;
  const _AvatarNotif({required this.nama, this.fotoUrl});

  @override
  Widget build(BuildContext context) {
    final huruf = nama.trim().isEmpty ? '?' : nama.trim().substring(0, 1).toUpperCase();
    final fallback = Container(
      width: 36,
      height: 36,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.sky100,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.sky200, width: 1.3),
      ),
      child: Text(
        huruf,
        style: sans(14, weight: FontWeight.w800, color: AppColors.primaryDark),
      ),
    );
    final url = fotoUrl?.trim() ?? '';
    if (!url.startsWith('https://') && !url.startsWith('http://')) return fallback;
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.sky200, width: 1.3),
      ),
      child: ClipOval(
        child: Image.network(
          url,
          width: 36,
          height: 36,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => fallback,
        ),
      ),
    );
  }
}
