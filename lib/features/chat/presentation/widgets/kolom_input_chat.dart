import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';

/// Baris input: tombol lampiran (+), kolom teks dengan mikrofon, dan tombol kirim.
class KolomInputChat extends StatelessWidget {
  final TextEditingController kontrol;
  final FocusNode fokus;
  final VoidCallback onKirim;
  final VoidCallback onLampirkan;
  final VoidCallback onMic;

  const KolomInputChat({
    super.key,
    required this.kontrol,
    required this.fokus,
    required this.onKirim,
    required this.onLampirkan,
    required this.onMic,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.slate200)),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Tooltip(
            message: 'Lampirkan foto',
            child: Material(
              color: AppColors.sky100,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onLampirkan,
                child: const SizedBox(
                  width: 46,
                  height: 46,
                  child: Icon(Icons.add_circle_outline, color: AppColors.primary),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: kontrol,
              focusNode: fokus,
              minLines: 1,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => onKirim(),
              style: sans(15, weight: FontWeight.w500, color: AppColors.ink),
              decoration: InputDecoration(
                hintText: 'Ketik pesan atau ajukan nego...',
                hintStyle: sans(14, color: AppColors.muted),
                filled: true,
                fillColor: const Color(0xFFEEEEF8),
                isDense: true,
                contentPadding: const EdgeInsets.fromLTRB(18, 14, 6, 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(26),
                  borderSide: BorderSide.none,
                ),
                suffixIcon: IconButton(
                  tooltip: 'Pesan suara',
                  icon: const Icon(Icons.mic_none, color: AppColors.muted),
                  onPressed: onMic,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Tooltip(
            message: 'Kirim',
            child: Material(
              color: AppColors.primaryDark,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onKirim,
                child: const SizedBox(
                  width: 50,
                  height: 50,
                  child: Icon(Icons.send, color: Colors.white, size: 21),
                ),
              ),
            ),
          ),
        ]),
      );
}
