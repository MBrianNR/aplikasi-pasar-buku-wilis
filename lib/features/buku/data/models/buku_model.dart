import '../../domain/entities/buku.dart';

class BukuModel extends Buku {
  const BukuModel({
    super.id,
    required super.tanggal,
    required super.judul,
    required super.kategori,
    required super.penulis,
    required super.jumlah,
    required super.pemasok,
    required super.harga,
    super.coverUrl,
    super.deskripsi,
    super.penerbit,
    super.tahunTerbit,
    super.kondisiFisik,
    super.jumlahHalaman,
    super.kiosId,
    super.fotoTambahanUrls,
  });

  static List<String> _stringList(dynamic value) {
    if (value is List) return value.whereType<String>().toList();
    return const [];
  }

  factory BukuModel.fromJson(Map<String, dynamic> j) => BukuModel(
        id: (j['id'] as num?)?.toInt(),
        tanggal: j['tanggal'] as String? ?? '',
        judul: j['judul'] as String? ?? '',
        kategori: j['kategori'] as String? ?? '',
        penulis: j['penulis'] as String? ?? '',
        jumlah: ((j['stok'] ?? j['jumlah']) as num?)?.toInt() ?? 0,
        pemasok: (j['kios_nama'] ?? j['pemasok'] ?? '') as String,
        harga: (j['harga'] as num?)?.toInt() ?? 0,
        coverUrl: j['cover_url'] as String?,
        deskripsi: j['deskripsi'] as String?,
        penerbit: j['penerbit'] as String?,
        tahunTerbit: j['tahun_terbit']?.toString(),
        kondisiFisik: j['kondisi_fisik'] as String?,
        jumlahHalaman: (j['jumlah_halaman'] as num?)?.toInt(),
        kiosId: j['kios_id'] as String?,
        fotoTambahanUrls: _stringList(j['foto_tambahan_urls']),
      );

  Map<String, dynamic> toJson() => {
        if (id != null) 'id': id,
        'tanggal': tanggal,
        'judul': judul,
        'kategori': kategori,
        'penulis': penulis,
        'jumlah': jumlah,
        'pemasok': pemasok,
        'harga': harga,
        if (coverUrl != null) 'cover_url': coverUrl,
        if (deskripsi != null) 'deskripsi': deskripsi,
        if (penerbit != null) 'penerbit': penerbit,
        if (tahunTerbit != null) 'tahun_terbit': tahunTerbit,
        if (kondisiFisik != null) 'kondisi_fisik': kondisiFisik,
        if (jumlahHalaman != null) 'jumlah_halaman': jumlahHalaman,
        if (kiosId != null) 'kios_id': kiosId,
        if (fotoTambahanUrls.isNotEmpty) 'foto_tambahan_urls': fotoTambahanUrls,
      };

  factory BukuModel.fromEntity(Buku b) => BukuModel(
        id: b.id,
        tanggal: b.tanggal,
        judul: b.judul,
        kategori: b.kategori,
        penulis: b.penulis,
        jumlah: b.jumlah,
        pemasok: b.pemasok,
        harga: b.harga,
        coverUrl: b.coverUrl,
        deskripsi: b.deskripsi,
        penerbit: b.penerbit,
        tahunTerbit: b.tahunTerbit,
        kondisiFisik: b.kondisiFisik,
        jumlahHalaman: b.jumlahHalaman,
        kiosId: b.kiosId,
        fotoTambahanUrls: b.fotoTambahanUrls,
      );
}
