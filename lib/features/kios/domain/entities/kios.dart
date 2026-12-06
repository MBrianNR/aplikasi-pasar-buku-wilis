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
    this.tersedia = false,
    this.menungguVerifikasi = false,
    this.statusOperasional = 'buka',
  });

  String get label => nama;
  String get labelStatus => switch (statusOperasional) {
        'tutup' => 'Tutup',
        'tutup_sementara' => 'Tutup sementara',
        _ => 'Buka',
      };
}
