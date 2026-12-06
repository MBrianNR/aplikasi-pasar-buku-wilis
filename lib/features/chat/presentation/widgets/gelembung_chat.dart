import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../domain/entities/lampiran_foto.dart';
import '../../domain/entities/penjual_chat.dart';
import '../../domain/entities/pesan_chat.dart';
import 'lampiran_foto_sheet.dart';

const double _rasioLebarMaks = 0.72;
const double _lebarAvatar = 36;

/// Foto penjual; bila tidak ada fotonya, tampil huruf inisial.
class AvatarChat extends StatelessWidget {
  final PenjualChat penjual;
  final double size;
  const AvatarChat(this.penjual, {super.key, this.size = _lebarAvatar});

  @override
  Widget build(BuildContext context) {
    final aset = penjual.avatar;
    if (aset != null) return AvatarAsset(aset, size: size);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(color: AppColors.sky100, shape: BoxShape.circle),
      child: Text(
        penjual.inisial,
        style: sans(size * 0.42, weight: FontWeight.w800, color: AppColors.primary),
      ),
    );
  }
}

/// Penanda tanggal di awal percakapan.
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
          child: Text(teks, style: sans(12, weight: FontWeight.w500, color: AppColors.body)),
        ),
      );
}

/// Teks pesan; nominal "Rp 220.000" ditonjolkan.
Widget _teksPesan(String teks, TextStyle dasar, TextStyle harga) {
  final pola = RegExp(r'Rp\s?\d{1,3}(?:\.\d{3})*');
  final anak = <InlineSpan>[];
  var akhir = 0;
  for (final m in pola.allMatches(teks)) {
    if (m.start > akhir) anak.add(TextSpan(text: teks.substring(akhir, m.start)));
    anak.add(TextSpan(text: m.group(0), style: harga));
    akhir = m.end;
  }
  if (akhir < teks.length) anak.add(TextSpan(text: teks.substring(akhir)));
  return Text.rich(TextSpan(style: dasar, children: anak));
}

Widget _gambarFoto(LampiranFoto f, {BoxFit fit = BoxFit.cover}) {
  final bytes = f.bytes;
  if (bytes != null) return Image.memory(bytes, fit: fit);
  return Image.asset(
    f.aset ?? '',
    fit: fit,
    errorBuilder: (_, __, ___) => Container(
      color: AppColors.sky100,
      alignment: Alignment.center,
      child: const Icon(Icons.image_not_supported_outlined, color: AppColors.muted),
    ),
  );
}

void _bukaFoto(BuildContext context, LampiranFoto f) {
  tampilkanFotoPenuh(
    context,
    image: _gambarFoto(f, fit: BoxFit.contain),
    badge: f.label.isNotEmpty ? f.label : null,
  );
}

/// Satu foto menjaga proporsi asli (full portrait/landscape); beberapa foto berdampingan.
class _KisiFoto extends StatelessWidget {
  final List<LampiranFoto> foto;
  const _KisiFoto(this.foto);

  @override
  Widget build(BuildContext context) {
    if (foto.length == 1) {
      final f = foto.first;
      final size = MediaQuery.sizeOf(context);
      return GestureDetector(
        onTap: () => _bukaFoto(context, f),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: size.width * 0.70,
              maxHeight: size.height * 0.54,
            ),
            child: Stack(children: [
              _gambarFoto(f, fit: BoxFit.contain),
              if (f.label.isNotEmpty)
                Positioned(
                  left: 7,
                  bottom: 7,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.56),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(f.label, style: sans(10, weight: FontWeight.w700, color: Colors.white)),
                  ),
                ),
            ]),
          ),
        ),
      );
    }
    return Row(children: [
        for (var i = 0; i < foto.length; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: GestureDetector(
              onTap: () => _bukaFoto(context, foto[i]),
              child: AspectRatio(
                aspectRatio: 1.6,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Stack(fit: StackFit.expand, children: [
                    _gambarFoto(foto[i]),
                    if (foto[i].label.isNotEmpty)
                      Positioned(
                        left: 6,
                        bottom: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.55),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(foto[i].label, style: sans(10, color: Colors.white)),
                        ),
                      ),
                  ]),
                ),
              ),
            ),
          ),
        ],
      ]);
  }
}

/// Pesan dari pengunjung: biru tua, rata kanan, dengan tanda terkirim/dibaca.
class GelembungPengunjung extends StatelessWidget {
  final PesanChat item;
  final bool lanjutan;
  const GelembungPengunjung(this.item, {super.key, this.lanjutan = false});

  @override
  Widget build(BuildContext context) {
    final maks = MediaQuery.of(context).size.width * _rasioLebarMaks;
    final dibaca = item.status == StatusPesan.dibaca;
    final dasar = sans(15, color: Colors.white, height: 1.4);
    final waktu = Row(mainAxisSize: MainAxisSize.min, children: [
      Text(formatJam(item.waktu), style: sans(11, color: Colors.white70)),
      const SizedBox(width: 4),
      Icon(Icons.done_all, size: 15, color: dibaca ? AppColors.sky200 : Colors.white54),
    ]);

    return Padding(
      padding: EdgeInsets.only(top: lanjutan ? 6 : 14, left: 16, right: 16),
      child: Align(
        alignment: Alignment.centerRight,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maks),
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 14, 8),
            decoration: const BoxDecoration(
              color: AppColors.primaryDark,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
                bottomLeft: Radius.circular(20),
                bottomRight: Radius.circular(6),
              ),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              if (item.adaFoto) ...[
                _KisiFoto(item.foto),
                const SizedBox(height: 8),
              ],
              if (item.isi.isNotEmpty)
                Wrap(
                  alignment: WrapAlignment.end,
                  crossAxisAlignment: WrapCrossAlignment.end,
                  spacing: 10,
                  runSpacing: 2,
                  children: [
                    _teksPesan(
                      item.isi,
                      dasar,
                      dasar.copyWith(
                        decoration: TextDecoration.underline,
                        decorationColor: AppColors.sky200,
                      ),
                    ),
                    waktu,
                  ],
                )
              else
                SizedBox(
                  width: double.infinity,
                  child: Align(alignment: Alignment.centerRight, child: waktu),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Pesan dari penjual: kartu putih dengan avatar. Avatar dan nama hanya tampil
/// pada pesan pertama dalam satu rangkaian (bukan [lanjutan]).
class GelembungPenjual extends StatelessWidget {
  final PesanChat item;
  final PenjualChat penjual;
  final bool lanjutan;
  const GelembungPenjual(this.item, {super.key, required this.penjual, this.lanjutan = false});

  @override
  Widget build(BuildContext context) {
    final maks = MediaQuery.of(context).size.width * _rasioLebarMaks;
    final dasar = sans(15, color: AppColors.ink, height: 1.4);

    return Padding(
      padding: EdgeInsets.only(top: lanjutan ? 6 : 14, left: 12, right: 16),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(
          width: _lebarAvatar,
          child: lanjutan ? null : AvatarChat(penjual),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maks),
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 14, 8),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: const Color(0xFFE6E8F4)),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(lanjutan ? 20 : 6),
                  topRight: const Radius.circular(20),
                  bottomLeft: const Radius.circular(20),
                  bottomRight: const Radius.circular(20),
                ),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                if (!lanjutan) ...[
                  Text(
                    penjual.nama,
                    style: sans(15, weight: FontWeight.w700, color: AppColors.primaryDark),
                  ),
                  const SizedBox(height: 6),
                ],
                if (item.adaFoto) ...[
                  _KisiFoto(item.foto),
                  const SizedBox(height: 8),
                ],
                if (item.isi.isNotEmpty)
                  _teksPesan(
                    item.isi,
                    dasar,
                    dasar.copyWith(color: AppColors.primary, fontWeight: FontWeight.w600),
                  ),
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    formatJam(item.waktu),
                    style: sans(11, color: AppColors.muted),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ]),
    );
  }
}

/// Muncul saat penjual sedang menyiapkan balasan.
class GelembungMengetik extends StatelessWidget {
  final PenjualChat penjual;
  const GelembungMengetik({super.key, required this.penjual});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 14, left: 12, right: 16),
        child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          AvatarChat(penjual),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: const Color(0xFFE6E8F4)),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text('sedang mengetik...', style: sans(13, color: AppColors.muted)),
          ),
        ]),
      );
}
