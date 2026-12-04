import '../../domain/entities/buku_populer.dart';
import '../../domain/entities/kios.dart';
import '../../domain/repositories/kios_repository.dart';
import '../datasources/kios_local_datasource.dart';
import '../datasources/kios_remote_datasource.dart';

class KiosRepositoryImpl implements KiosRepository {
  final KiosLocalDataSource localDataSource;
  final KiosRemoteDataSource remoteDataSource;

  KiosRepositoryImpl(this.localDataSource, this.remoteDataSource);

  @override
  List<Kios> getDaftarKios() => localDataSource.getDaftarKios();

  @override
  Future<List<Kios>> refreshDaftarKios() async {
    final remote = await remoteDataSource.getDaftarKios();
    final byKode = {for (final kios in remote) kios.kode.toUpperCase(): kios};
    // Backend menjadi sumber status okupansi. Slot yang tidak dikirim backend
    // berarti kosong dan tersedia, tetapi susunan denah lokal tetap dipakai.
    return localDataSource.getDaftarKios().map((slot) {
      final kiosServer = byKode[slot.kode.toUpperCase()];
      if (kiosServer != null) return kiosServer;
      return Kios(
        kode: slot.kode,
        nama: 'Stan tersedia',
        pemilik: 'Belum ada pemilik',
        spesialisasi: const [],
        jumlahArsip: 'Siap didaftarkan',
        buka: false,
        tersedia: true,
      );
    }).toList();
  }

  @override
  List<BukuPopuler> getBukuPopuler() => localDataSource.getBukuPopuler();

  @override
  List<Fasilitas> getFasilitasPublik() => localDataSource.getFasilitasPublik();
}
