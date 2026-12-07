import '../../domain/entities/buku_temuan.dart';
import '../../domain/entities/kategori.dart';

abstract class BukuLocalDataSource {
  List<KategoriRingkas> getKategoriRingkas();
  List<KategoriTematik> getKategoriTematik();
  List<BukuTemuan> getBukuTemuan();
}

class BukuLocalDataSourceImpl implements BukuLocalDataSource {
  static const _kategoriRingkas = [
    KategoriRingkas('Buku Pelajaran', 'SD, SMP, SMA &...', '1.820 eks', 0,
        kategoriApi: ['Buku Pelajaran']),
    KategoriRingkas('Buku Kuliah & Referensi Akademik', 'Kedokteran, Hukum,...', '940 eks', 1,
        kategoriApi: ['Buku Kuliah & Referensi Akademik']),
    KategoriRingkas('Kamus & Bahasa', 'Belanda, Jawa Kuno,...', '430 eks', 2,
        kategoriApi: ['Kamus & Bahasa']),
    KategoriRingkas(
        'Komik & Manga', 'Tatank, Petruk, Kungfu...', '1.150 eks', 3,
        kategoriApi: ['Komik']),
    KategoriRingkas(
        'Agama & Filsafat', 'Kitab Kuning, Tasawuf,...', '610 eks', 4,
        kategoriApi: ['Agama & Kitab']),
    KategoriRingkas('Majalah Antik', 'Tempo 70–an, Star...', '320 eks', 5,
        kategoriApi: ['Majalah']),
  ];

  static const _bukuTemuan = <BukuTemuan>[];

  static const _kategoriTematik = [
    KategoriTematik(
      label: 'KLASIK',
      jumlah: '2.410+ Buku',
      nama: 'Novel & Sastra',
      deskripsi:
          'Novel klasik, sastra Indonesia, cerita fiksi, dan karya pengarang Nusantara...',
      lorong: 'Lorong Blok A & B',
      gambar: 'assets/images/kategori_1.png',
      kategoriApi: ['Novel & Sastra'],
    ),
    KategoriTematik(
      label: 'STUDI',
      jumlah: '1.820+ Buku',
      nama: 'Buku Pelajaran',
      deskripsi:
          'Buku pelajaran SD, SMP, SMA/SMK, buku paket, dan materi belajar...',
      lorong: 'Lorong Blok B',
      gambar: 'assets/images/kategori_2.png',
      kategoriApi: ['Buku Pelajaran'],
    ),
    KategoriTematik(
      label: 'AKADEMIK',
      jumlah: '940+ Buku',
      nama: 'Buku Kuliah & Referensi Akademik',
      deskripsi:
          'Buku perkuliahan, referensi jurusan, penelitian, dan ilmu terapan...',
      lorong: 'Lorong Blok A',
      gambar: 'assets/images/kategori_3.png',
      kategoriApi: ['Buku Kuliah & Referensi Akademik'],
    ),
    KategoriTematik(
      label: 'LEKSIKON',
      jumlah: '430+ Buku',
      nama: 'Kamus & Bahasa',
      deskripsi:
          'Kamus bahasa Indonesia dan asing, tesaurus, serta buku tata bahasa...',
      lorong: 'Lorong Blok C',
      gambar: 'assets/images/kategori_4.png',
      kategoriApi: ['Kamus & Bahasa'],
    ),
    KategoriTematik(
      label: 'POPULER',
      jumlah: '1.150+ Buku',
      nama: 'Komik',
      deskripsi:
          'Komik Indonesia, manga, cerita bergambar, dan komik anak...',
      lorong: 'Lorong Blok B',
      gambar: 'assets/images/kategori_5.png',
      kategoriApi: ['Komik'],
    ),
    KategoriTematik(
      label: 'PESANTREN',
      jumlah: '610+ Buku',
      nama: 'Agama & Kitab',
      deskripsi:
          'Al-Qur’an, kitab keagamaan, fikih, tafsir, dan buku kajian agama...',
      lorong: 'Lorong Blok A & C',
      gambar: 'assets/images/kategori_6.png',
      kategoriApi: ['Agama & Kitab'],
    ),
    KategoriTematik(
      label: 'PERIODIK',
      jumlah: '320+ Koleksi',
      nama: 'Majalah',
      deskripsi:
          'Majalah umum, ilmu pengetahuan, hiburan, serta terbitan berkala lama...',
      lorong: 'Lorong Blok C',
      gambar: 'assets/images/kategori_7.png',
      kategoriApi: ['Majalah'],
      satuan: 'Koleksi',
    ),
    KategoriTematik(
      label: 'LANGKA',
      jumlah: '180+ Koleksi',
      nama: 'Buku Langka & Antik',
      deskripsi:
          'Buku edisi lama, cetakan terbatas, naskah, dan koleksi bernilai sejarah...',
      lorong: 'Lorong Blok C Kolektor',
      gambar: 'assets/images/kategori_8.png',
      kategoriApi: ['Buku Langka & Antik'],
      satuan: 'Koleksi',
    ),
  ];

  @override
  List<KategoriRingkas> getKategoriRingkas() => _kategoriRingkas;

  @override
  List<KategoriTematik> getKategoriTematik() => _kategoriTematik;

  @override
  List<BukuTemuan> getBukuTemuan() => _bukuTemuan;
}
