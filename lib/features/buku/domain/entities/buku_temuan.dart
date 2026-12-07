class BukuTemuan {
  final String gambar;
  final String? gambarUrl;
  final String info;
  final String stokTersedia;
  final String judul;
  final String penulis;
  final String harga;
  final String kios;
  final String kategori;
  final String penerbit;
  final String tahunTerbit;
  final String jumlahHalaman;
  final String kondisi;
  final String rating;
  final String jumlahUlasan;
  final String jumlahTerjual;
  final String namaToko;
  final String pemilikToko;
  final String lokasiToko;
  final String jamBuka;
  final String ringkasan;
  final String catatanToko;
  final String fotoPenjual;
  final String? fotoTokoUrl;
  // Status operasional toko dari backend: buka | tutup_sementara | tutup | di_luar_jam.
  // Dipakai supaya detail buku langsung menampilkan status yang sama dengan profil toko.
  final String? statusToko;
  final List<String> galeri;

  const BukuTemuan({
    required this.gambar,
    this.gambarUrl,
    required this.info,
    this.stokTersedia = 'Tidak dicantumkan',
    required this.judul,
    required this.penulis,
    required this.harga,
    required this.kios,
    this.kategori = 'Novel & Sastra Klasik',
    this.penerbit = 'Tidak dicantumkan',
    this.tahunTerbit = 'Tidak dicantumkan',
    this.jumlahHalaman = 'Tidak dicantumkan',
    this.kondisi = 'Tidak dicantumkan',
    this.rating = '4.9',
    this.jumlahUlasan = '48',
    this.jumlahTerjual = '120+ Terjual di Wilis',
    this.namaToko = 'Tidak dicantumkan',
    this.pemilikToko = 'Tidak dicantumkan',
    this.lokasiToko = 'Tidak dicantumkan',
    this.jamBuka = '08.30 - 18.00',
    this.ringkasan = 'Tidak dicantumkan',
    this.catatanToko =
        'Silakan tanyakan ketersediaan dan kondisi buku langsung kepada penjual.',
    this.fotoPenjual = 'assets/images/avatar_default.jpg',
    this.fotoTokoUrl,
    this.statusToko,
    this.galeri = const [],
  });
}
