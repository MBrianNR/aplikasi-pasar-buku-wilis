import 'package:flutter/foundation.dart';

import '../../../buku/domain/entities/buku.dart';
import '../../../buku/domain/usecases/get_buku_list_usecase.dart';
import '../../domain/entities/buku_populer.dart' show Fasilitas;
import '../../domain/entities/kios.dart';
import '../../domain/usecases/get_daftar_kios_usecase.dart';
import '../../domain/usecases/get_fasilitas_usecase.dart';

class DenahViewModel extends ChangeNotifier {
  final GetDaftarKiosUseCase getDaftarKiosUseCase;
  final GetBukuListUseCase getBukuListUseCase;
  final GetFasilitasPublikUseCase getFasilitasPublikUseCase;

  late List<Kios> daftarKios;
  bool kiosTersinkron = false;
  bool kiosGagalDimuat = false;
  late final List<Fasilitas> fasilitasPublik;
  List<Buku> bukuKios = const [];
  bool memuatBukuKios = false;
  String? errorBukuKios;
  int _permintaanBuku = 0;

  int _terpilih = 3; // Slot keempat pada denah
  bool _tidakDitemukan = false;
  final Set<String> _disimpan = {};

  DenahViewModel({
    required this.getDaftarKiosUseCase,
    required this.getBukuListUseCase,
    required this.getFasilitasPublikUseCase,
  }) {
    daftarKios = getDaftarKiosUseCase.execute();
    fasilitasPublik = getFasilitasPublikUseCase.execute();
    refreshKios();
  }

  Future<void> refreshKios() async {
    try {
      final hasil = await getDaftarKiosUseCase.refresh();
      daftarKios = hasil;
      kiosTersinkron = true;
      kiosGagalDimuat = false;
      if (_terpilih >= daftarKios.length) _terpilih = 0;
      notifyListeners();
      muatBukuKios();
    } catch (_) {
      // Denah tetap dapat dipakai dengan slot lokal jika server sementara gagal.
      kiosGagalDimuat = true;
      notifyListeners();
    }
  }

  int get terpilih => _terpilih;
  bool get tidakDitemukan => _tidakDitemukan;
  Kios get kiosTerpilih => daftarKios[_terpilih];
  bool isDisimpan(String kode) => _disimpan.contains(kode);

  void setTerpilih(int index) {
    if (index >= 0 && index < daftarKios.length) {
      _terpilih = index;
      _tidakDitemukan = false;
      notifyListeners();
      muatBukuKios();
    }
  }

  void cariKios(String teks) {
    final q = teks.toLowerCase().replaceAll('kios', '').trim();
    if (q.isEmpty) {
      _tidakDitemukan = false;
      notifyListeners();
      return;
    }
    final i = daftarKios.indexWhere(
        (k) => k.kode.toLowerCase().contains(q) || k.nama.toLowerCase().contains(q));
    _tidakDitemukan = i < 0;
    if (i >= 0 && i != _terpilih) {
      _terpilih = i;
      muatBukuKios();
    }
    notifyListeners();
  }

  Future<void> muatBukuKios() async {
    final kios = kiosTerpilih;
    final permintaan = ++_permintaanBuku;
    if (kios.tersedia || kios.menungguVerifikasi) {
      bukuKios = const [];
      memuatBukuKios = false;
      errorBukuKios = null;
      notifyListeners();
      return;
    }

    bukuKios = const [];
    memuatBukuKios = true;
    errorBukuKios = null;
    notifyListeners();
    try {
      final hasil = await getBukuListUseCase.execute(kiosId: kios.kode);
      if (permintaan != _permintaanBuku) return;
      bukuKios = hasil;
    } catch (_) {
      if (permintaan != _permintaanBuku) return;
      errorBukuKios = 'Daftar buku kios gagal dimuat. Periksa koneksi internet.';
    } finally {
      if (permintaan == _permintaanBuku) {
        memuatBukuKios = false;
        notifyListeners();
      }
    }
  }

  void toggleSimpan(String kode) {
    if (_disimpan.contains(kode)) {
      _disimpan.remove(kode);
    } else {
      _disimpan.add(kode);
    }
    notifyListeners();
  }
}
