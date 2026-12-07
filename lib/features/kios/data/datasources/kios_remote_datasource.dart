import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/entities/kios.dart';

abstract class KiosRemoteDataSource {
  Future<List<Kios>> getDaftarKios();
}

class KiosRemoteDataSourceImpl implements KiosRemoteDataSource {
  final String apiBaseUrl;
  final http.Client client;

  KiosRemoteDataSourceImpl({required this.apiBaseUrl, http.Client? client})
      : client = client ?? http.Client();

  @override
  Future<List<Kios>> getDaftarKios() async {
    final response = await client
        .get(Uri.parse('$apiBaseUrl/pengunjung/denah'),
            headers: const {'Accept': 'application/json'})
        .timeout(const Duration(seconds: 15));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Data denah gagal dimuat (${response.statusCode}).');
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    final data = decoded is Map ? decoded['data'] : null;
    final rows = data is Map ? data['kios'] : null;
    if (rows is! List) throw const FormatException('Format data denah tidak sesuai.');

    return rows.whereType<Map>().map((row) {
      final json = Map<String, dynamic>.from(row);
      final status = json['status']?.toString().toLowerCase();
      // Status yang dipilih pemilik/admin menjadi acuan label kios di aplikasi.
      // status_efektif hanya menyatakan kios berada di luar jam operasional.
      final statusOperasional = (json['status_operasional'] ?? json['status_efektif'])
              ?.toString()
              .toLowerCase() ??
          (status == 'tutup' ? 'tutup_sementara' : 'buka');
      final spesialisasi = json['spesialisasi'];
      return Kios(
        kode: json['id']?.toString() ?? '',
        nama: json['nama']?.toString() ?? 'Toko belum diberi nama',
        pemilik: json['pemilik']?.toString() ?? '',
        avatar: json['foto_toko_url']?.toString(),
        jamOperasional: json['jam_operasional']?.toString(),
        jamBuka: json['jam_buka']?.toString(),
        jamTutup: json['jam_tutup']?.toString(),
        spesialisasi: spesialisasi is List
            ? spesialisasi.map((item) => item.toString()).toList()
            : const [],
        jumlahArsip: '${json['jumlah_judul'] ?? 0} Koleksi',
        buka: statusOperasional == 'buka',
        tersedia: false,
        menungguVerifikasi: status == 'pending',
        statusOperasional: statusOperasional,
      );
    }).where((kios) => kios.kode.isNotEmpty).toList();
  }
}
