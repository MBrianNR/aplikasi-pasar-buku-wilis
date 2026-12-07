class Kios {
  final String kode;
  final String nama;
  final String pemilik;
  final String tutup;
  final bool buka;
  final List<String> spesialisasi;
  final String jumlahArsip;
  final String? avatar;
  final String? jamOperasional;
  // Jam buka/tutup hasil olahan backend, format "08:30" (WIB)
  final String? jamBuka;
  final String? jamTutup;
  final bool tersedia;
  final bool menungguVerifikasi;
  final String statusOperasional;

  const Kios({
    required this.kode,
    required this.nama,
    required this.pemilik,
    required this.spesialisasi,
    required this.jumlahArsip,
    this.buka = true,
    this.tutup = '18.00',
    this.avatar,
    this.jamOperasional,
    this.jamBuka,
    this.jamTutup,
    this.tersedia = false,
    this.menungguVerifikasi = false,
    this.statusOperasional = 'buka',
  });

  String get label => nama;
  /// statusOperasional berasal dari backend dan sudah memperhitungkan jam buka/tutup:
  /// buka | tutup_sementara | tutup | di_luar_jam
  String get labelStatus => switch (statusOperasional) {
        'tutup' || 'di_luar_jam' => 'Tutup',
        'tutup_sementara' => 'Tutup sementara',
        _ => 'Buka',
      };

  String? get jamBukaTampil => jamBuka?.replaceAll(':', '.');
  String? get jamTutupTampil => jamTutup?.replaceAll(':', '.');

  /// Contoh: "08.30 - 17.00" (null kalau jam belum dicantumkan)
  String? get rentangJam => jamBukaTampil == null || jamTutupTampil == null
      ? null
      : '$jamBukaTampil - $jamTutupTampil';
}
