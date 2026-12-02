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
    // Slot denah tetap bersumber dari daftar lokal agar susunan 2x4 tidak berubah.
    return localDataSource
        .getDaftarKios()
        .map((slot) => byKode[slot.kode.toUpperCase()] ?? slot)
        .toList();
  }

  @override
  List<BukuPopuler> getBukuPopuler() => localDataSource.getBukuPopuler();

  @override
  List<Fasilitas> getFasilitasPublik() => localDataSource.getFasilitasPublik();
}
