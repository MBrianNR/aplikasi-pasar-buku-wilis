import '../../domain/entities/buku_populer.dart';
import '../../domain/entities/kios.dart';

abstract class KiosLocalDataSource {
  List<Kios> getDaftarKios();
  List<BukuPopuler> getBukuPopuler();
  List<Fasilitas> getFasilitasPublik();
}

class KiosLocalDataSourceImpl implements KiosLocalDataSource {
  static const _daftarKios = [
    Kios(
      kode: 'A-01',
      nama: 'Stan tersedia',
      pemilik: 'Belum ada pemilik',
      spesialisasi: [],
      jumlahArsip: 'Siap didaftarkan',
      buka: false,
      tersedia: true,
    ),
    Kios(
      kode: 'A-02',
      nama: 'Stan tersedia',
      pemilik: 'Belum ada pemilik',
      spesialisasi: [],
      jumlahArsip: 'Siap didaftarkan',
      buka: false,
      tersedia: true,
    ),
    Kios(
      kode: 'A-03',
      nama: 'Stan tersedia',
      pemilik: 'Belum ada pemilik',
      spesialisasi: [],
      jumlahArsip: 'Siap didaftarkan',
      buka: false,
      tersedia: true,
    ),
    Kios(
      kode: 'A-04',
      nama: 'Stan tersedia',
      pemilik: 'Belum ada pemilik',
      spesialisasi: [],
      jumlahArsip: 'Siap didaftarkan',
      buka: false,
      tersedia: true,
    ),
    Kios(
      kode: 'B-01',
      nama: 'Stan tersedia',
      pemilik: 'Belum ada pemilik',
      spesialisasi: [],
      jumlahArsip: 'Siap didaftarkan',
      buka: false,
      tersedia: true,
    ),
    Kios(
      kode: 'B-02',
      nama: 'Stan tersedia',
      pemilik: 'Belum ada pemilik',
      spesialisasi: [],
      jumlahArsip: 'Siap didaftarkan',
      buka: false,
      tersedia: true,
    ),
    Kios(
      kode: 'B-03',
      nama: 'Stan tersedia',
      pemilik: 'Belum ada pemilik',
      spesialisasi: [],
      jumlahArsip: 'Siap didaftarkan',
      buka: false,
      tersedia: true,
    ),
    Kios(
      kode: 'B-04',
      nama: 'Stan tersedia',
      pemilik: 'Belum ada pemilik',
      spesialisasi: [],
      jumlahArsip: 'Siap didaftarkan',
      buka: false,
      tersedia: true,
    ),
  ];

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
