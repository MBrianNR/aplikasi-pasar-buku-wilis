import '../entities/buku.dart';
import '../entities/buku_temuan.dart';
import '../entities/kategori.dart';

abstract class BukuRepository {
  Future<List<Buku>> getBukuList({String? kiosId});
  Future<Buku> createBuku(Buku buku);
  Future<Buku> updateBuku(Buku buku);
  Future<void> deleteBuku(int id);
  List<KategoriRingkas> getKategoriRingkas();
  List<KategoriTematik> getKategoriTematik();
  List<BukuTemuan> getBukuTemuan();
}
