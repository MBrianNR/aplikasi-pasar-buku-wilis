import 'package:flutter/material.dart';

const _biru = Color(0xFF0284C7);
const _gelap = Color(0xFF0F172A);
const _abu = Color(0xFF64748B);

/// Menampilkan popup notifikasi di pojok kanan atas.
/// Hasilnya true jika pengguna menekan "Lihat Postingan".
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
    barrierColor: Colors.black26,
    transitionDuration: const Duration(milliseconds: 350),
    // Animasi: membesar dari pojok kanan atas, meluncur turun, dan memudar
    transitionBuilder: (_, animasi, __, child) {
      final gerak = CurvedAnimation(
        parent: animasi,
        curve: Curves.easeOutBack,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: CurvedAnimation(parent: animasi, curve: Curves.easeOut),
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, -0.08),
            end: Offset.zero,
          ).animate(gerak),
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.8, end: 1).animate(gerak),
            alignment: Alignment.topRight,
            child: child,
          ),
        ),
      );
    },
    pageBuilder: (ctx, _, __) => SafeArea(
      child: Align(
        alignment: Alignment.topRight,
        child: Padding(
          // 64 = jarak agar popup muncul di bawah app bar
          padding: const EdgeInsets.fromLTRB(16, 64, 16, 16),
          child: Material(
            color: Colors.white,
            elevation: 8,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: Color(0xFFBAE6FD)),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(14),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.circle, size: 8, color: _biru),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Postingan Baru ($waktu)',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: _biru,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          icon: const Icon(Icons.close, size: 18),
                          visualDensity: VisualDensity.compact,
                          tooltip: 'Tutup',
                        ),
                      ],
                    ),
                    const Divider(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          radius: 20,
                          backgroundImage:
                              fotoUrl == null ? null : NetworkImage(fotoUrl),
                          child: fotoUrl == null
                              ? const Icon(Icons.person)
                              : null,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                nama,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: _gelap,
                                ),
                              ),
                              if (stan != null)
                                Container(
                                  margin: const EdgeInsets.only(top: 4),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFE0F2FE),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    stan,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: _biru,
                                    ),
                                  ),
                                ),
                              const SizedBox(height: 6),
                              Text(
                                '"$isi"',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 13, color: _gelap),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: const Text('Abaikan',
                              style: TextStyle(color: _abu)),
                        ),
                        FilledButton.icon(
                          onPressed: () => Navigator.pop(ctx, true),
                          style: FilledButton.styleFrom(
                              backgroundColor: _biru),
                          icon: const Icon(Icons.visibility_outlined, size: 16),
                          label: const Text('Lihat Postingan'),
                        ),
                      ],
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
  return lihat ?? false;
}
