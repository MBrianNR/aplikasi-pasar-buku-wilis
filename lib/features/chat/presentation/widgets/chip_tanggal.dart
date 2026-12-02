import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';

class ChipTanggal extends StatelessWidget {
  final String teks;
  const ChipTanggal(this.teks, {super.key});

  @override
  Widget build(BuildContext context) => Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            color: const Color(0xFFE7EBFE),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            teks,
            style: sans(12, weight: FontWeight.w500, color: AppColors.body),
          ),
        ),
      );
}
