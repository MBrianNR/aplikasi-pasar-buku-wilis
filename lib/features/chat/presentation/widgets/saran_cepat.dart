import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';

/// Pertanyaan yang sering diajukan; ketuk untuk langsung mengirimnya.
class SaranCepat {
  final IconData ikon;
  final String teks;
  const SaranCepat(this.ikon, this.teks);
}

const List<SaranCepat> daftarSaranCepat = [
  SaranCepat(Icons.photo_camera_outlined, 'Bisa foto halaman depan?'),
  SaranCepat(Icons.schedule, 'Kios buka sampai jam berapa?'),
  SaranCepat(Icons.sell_outlined, 'Bisa nego harga?'),
  SaranCepat(Icons.menu_book_outlined, 'Masih ada stok?'),
];

class BarisSaranCepat extends StatelessWidget {
  final ValueChanged<String> onPilih;
  const BarisSaranCepat({super.key, required this.onPilih});

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 46,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          itemCount: daftarSaranCepat.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (context, i) {
            final s = daftarSaranCepat[i];
            return Material(
              color: AppColors.sky100,
              shape: const StadiumBorder(side: BorderSide(color: AppColors.sky200)),
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: () => onPilih(s.teks),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(s.ikon, size: 16, color: AppColors.primary),
                    const SizedBox(width: 6),
                    Text(
                      s.teks,
                      style: sans(12.5, weight: FontWeight.w600, color: AppColors.primaryDark),
                    ),
                  ]),
                ),
              ),
            );
          },
        ),
      );
}
