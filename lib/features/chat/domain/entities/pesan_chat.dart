import 'lampiran_foto.dart';

enum StatusPesan { terkirim, dibaca }

class PesanChat {
  final String id;
  final String isi;
  final bool dariPengunjung;
  final DateTime waktu;
  final List<LampiranFoto> foto;
  StatusPesan status;

  PesanChat({
    required this.id,
    required this.isi,
    required this.dariPengunjung,
    required this.waktu,
    this.foto = const [],
    this.status = StatusPesan.terkirim,
  });

  bool get adaFoto => foto.isNotEmpty;
}
