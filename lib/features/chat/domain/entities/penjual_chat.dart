/// Lawan bicara pada chat: pemilik satu kios.
class PenjualChat {
  final String kodeKios;
  final String nama;
  final String namaToko;
  final bool buka;
  final String tutup;
  final String? avatar;

  const PenjualChat({
    required this.kodeKios,
    required this.nama,
    required this.namaToko,
    this.buka = true,
    this.tutup = '18.00',
    this.avatar,
  });

  /// Contoh: "Toko Barokah (Blok A-04)".
  /// Pemasok tanpa kode blok cukup ditampilkan nama tokonya.
  String get subjudul => RegExp(r'^[A-Z]-\d+$').hasMatch(kodeKios)
      ? '$namaToko (Blok $kodeKios)'
      : namaToko;

  /// Huruf pengganti foto, diambil dari nama belakang (H. Ridwan -> R).
  String get inisial {
    final kata = nama.trim().split(' ').where((k) => k.isNotEmpty).toList();
    return kata.isEmpty ? '?' : kata.last.substring(0, 1).toUpperCase();
  }
}
