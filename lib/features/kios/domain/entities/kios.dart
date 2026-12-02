class Kios {
  final String kode;
  final String nama;
  final String pemilik;
  final String tutup;
  final bool buka;
  final List<String> spesialisasi;
  final String jumlahArsip;
  final String? avatar;
  final bool tersedia;
  final bool menungguVerifikasi;

  const Kios({
    required this.kode,
    required this.nama,
    required this.pemilik,
    required this.spesialisasi,
    required this.jumlahArsip,
    this.buka = true,
    this.tutup = '18.00',
    this.avatar,
    this.tersedia = false,
    this.menungguVerifikasi = false,
  });

  String get label => nama.replaceFirst('Toko Buku ', '');
}
