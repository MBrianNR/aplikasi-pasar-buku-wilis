class KomentarForum {
  final int? id;
  final String nama;
  final String kios;
  final String waktu;
  final String isi;
  final String avatar;

  const KomentarForum({
    this.id,
    required this.nama,
    required this.kios,
    required this.waktu,
    required this.isi,
    required this.avatar,
  });
}

class PostForum {
  final int? id;
  final String status;
  final String judul;
  final String nama;
  final String kios;
  final String waktu;
  final String isi;
  final String avatar;
  final List<String> gambar;
  final KomentarForum? balasan;
  int suka;
  int komentar;
  bool disukai;
  final List<KomentarForum> balasanTambahan = [];

  PostForum({
    this.id,
    this.status = 'disetujui',
    this.judul = '',
    required this.nama,
    required this.waktu,
    required this.isi,
    required this.avatar,
    this.kios = '',
    this.gambar = const [],
    this.balasan,
    this.suka = 0,
    this.komentar = 0,
    this.disukai = false,
  });

  void tambahBalasan(KomentarForum balasanBaru) {
    balasanTambahan.add(balasanBaru);
    komentar++;
  }

  void gantiBalasan(List<KomentarForum> balasanBaru) {
    balasanTambahan
      ..clear()
      ..addAll(balasanBaru);
    komentar = balasanBaru.length + (balasan == null ? 0 : 1);
  }
}
