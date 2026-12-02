class Buku {
  final int? id;
  final String tanggal;
  final String judul;
  final String kategori;
  final String penulis;
  final String pemasok;
  final int jumlah;
  final int harga;
  final String? coverUrl;
  final String? deskripsi;
  final String? penerbit;
  final String? tahunTerbit;
  final String? kondisiFisik;
  final int? jumlahHalaman;
  final String? kiosId;
  final List<String> fotoTambahanUrls;

  const Buku({
    this.id,
    required this.tanggal,
    required this.judul,
    required this.kategori,
    required this.penulis,
    required this.jumlah,
    required this.pemasok,
    required this.harga,
    this.coverUrl,
    this.deskripsi,
    this.penerbit,
    this.tahunTerbit,
    this.kondisiFisik,
    this.jumlahHalaman,
    this.kiosId,
    this.fotoTambahanUrls = const [],
  });
}
