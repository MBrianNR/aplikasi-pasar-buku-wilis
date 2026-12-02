import '../entities/buku_populer.dart';
import '../entities/kios.dart';

abstract class KiosRepository {
  List<Kios> getDaftarKios();
  Future<List<Kios>> refreshDaftarKios();
  List<BukuPopuler> getBukuPopuler();
  List<Fasilitas> getFasilitasPublik();
}
