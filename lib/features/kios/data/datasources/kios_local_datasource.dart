import '../../domain/entities/buku_populer.dart';
import '../../domain/entities/kios.dart';

abstract class KiosLocalDataSource {
  List<Kios> getDaftarKios();
  List<BukuPopuler> getBukuPopuler();
  List<Fasilitas> getFasilitasPublik();
}

class KiosLocalDataSourceImpl implements KiosLocalDataSource {
  static final List<Kios> _daftarKios = [
    for (var i = 1; i <= 21; i++) _slot("A-${i.toString().padLeft(2, '0')}"),
    for (var i = 1; i <= 23; i++) _slot("B-${i.toString().padLeft(2, '0')}"),
    for (var i = 1; i <= 22; i++) _slot("C-${i.toString().padLeft(2, '0')}"),
  ];

  static Kios _slot(String kode) => Kios(
        kode: kode,
        nama: 'Stan tersedia',
        pemilik: 'Belum ada pemilik',
        spesialisasi: const [],
        jumlahArsip: 'Siap didaftarkan',
        buka: false,
        tersedia: true,
      );

  static const _bukuPopuler = [
    BukuPopuler('Bumi Manusia', 'Pramoedya A.T.', 'assets/images/buku_bumi_manusia.png'),
    BukuPopuler('Ronggeng Dukuh Paruk', 'Ahmad Tohari', 'assets/images/buku_ronggeng.png'),
    BukuPopuler('Tafsir Jalalain', 'Cetakan Menara', 'assets/images/buku_tafsir.png'),
  ];

  static const _fasilitasPublik = [
    Fasilitas('Lahan Parkir', 'Depan Jl. Simpang Wilis'),
    Fasilitas('Musholla', 'Ujung Lorong Selatan'),
    Fasilitas('Toilet Umum', 'Ujung Lorong Selatan'),
  ];

  @override
  List<Kios> getDaftarKios() => _daftarKios;

  @override
  List<BukuPopuler> getBukuPopuler() => _bukuPopuler;

  @override
  List<Fasilitas> getFasilitasPublik() => _fasilitasPublik;
}
