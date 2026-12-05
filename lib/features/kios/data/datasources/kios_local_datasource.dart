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
    Fasilitas(
      'Lahan Parkir',
      'Depan Jl. Simpang Wilis',
      'Area parkir pengunjung di halaman depan dengan lantai paving block dan kanopi teduh.',
      'parkir',
    ),
    Fasilitas(
      'Musholla Al-Ikhlas',
      'Ujung Lorong Barat',
      'Musholla berkeramik biru-putih dengan pintu kuning lengkung terakota, roster berlian, dan karpet sajadah hijau.',
      'musholla',
    ),
    Fasilitas(
      'Tempat Air Wudhu',
      'Samping Musholla Al-Ikhlas',
      'Area wudhu 4 pancuran chrome dengan aliran air bersih, saluran grating stainless, pijakan kaki, dan rak sandal.',
      'wudhu',
    ),
    Fasilitas(
      'Kamar Mandi / Toilet',
      'Samping Tempat Wudhu',
      'Toilet umum 2 bilik (KM 1 & KM 2) lengkap dengan bak mandi berair jernih, gayung, kloset, dan wastafel cermin.',
      'km',
    ),
    Fasilitas(
      'Kantor Pengelola',
      'Ujung Lorong Timur',
      'Kantor informasi & pengelolaan pasar bercat biru dengan kanopi, taman bata merah, dan layanan pengunjung.',
      'kantor',
    ),
  ];

  @override
  List<Kios> getDaftarKios() => _daftarKios;

  @override
  List<BukuPopuler> getBukuPopuler() => _bukuPopuler;

  @override
  List<Fasilitas> getFasilitasPublik() => _fasilitasPublik;
}
