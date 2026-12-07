import 'package:flutter/foundation.dart';

import '../../../buku/domain/entities/buku.dart';
import '../../../buku/domain/usecases/get_buku_list_usecase.dart';
import '../../../buku/presentation/viewmodels/koleksi_pribadi_viewmodel.dart';
import '../../domain/entities/buku_populer.dart' show Fasilitas;
import '../../domain/entities/kios.dart';
import '../../domain/usecases/get_daftar_kios_usecase.dart';
import '../../domain/usecases/get_fasilitas_usecase.dart';

class DenahViewModel extends ChangeNotifier {
  final GetDaftarKiosUseCase getDaftarKiosUseCase;
  final GetBukuListUseCase getBukuListUseCase;
  final GetFasilitasPublikUseCase getFasilitasPublikUseCase;
  final KoleksiPribadiViewModel? koleksiPribadi;

  late List<Kios> daftarKios;
  bool kiosTersinkron = false;
  bool kiosGagalDimuat = false;
  late final List<Fasilitas> fasilitasPublik;
  List<Buku> bukuKios = const [];
  bool memuatBukuKios = false;
  String? errorBukuKios;
  int _permintaanBuku = 0;

  int? _terpilih;
  bool _tidakDitemukan = false;
  final Set<String> _disimpan = {};

  DenahViewModel({
    required this.getDaftarKiosUseCase,
    required this.getBukuListUseCase,
    required this.getFasilitasPublikUseCase,
    this.koleksiPribadi,
  }) {
    daftarKios = getDaftarKiosUseCase.execute();
    fasilitasPublik = getFasilitasPublikUseCase.execute();
    koleksiPribadi?.addListener(notifyListeners);
    refreshKios();
  }

  Future<void> refreshKios() async {
    try {
      final hasil = await getDaftarKiosUseCase.refresh();
      daftarKios = hasil;
      kiosTersinkron = true;
      kiosGagalDimuat = false;
      if (_terpilih != null && _terpilih! >= daftarKios.length) {
        _terpilih = null;
      }
      notifyListeners();
      muatBukuKios();
    } catch (_) {
      // Denah tetap dapat dipakai dengan slot lokal jika server sementara gagal.
      kiosGagalDimuat = true;
      notifyListeners();
    }
  }

  int? get terpilih => _terpilih;
  bool get tidakDitemukan => _tidakDitemukan;
  Kios? get kiosTerpilih =>
      _terpilih == null ? null : daftarKios[_terpilih!];
  bool isDisimpan(String kode) =>
      koleksiPribadi?.isKiosTersimpan(kode) ?? _disimpan.contains(kode);

  void setTerpilih(int index) {
    if (index >= 0 && index < daftarKios.length) {
      _terpilih = index;
      _tidakDitemukan = false;
      notifyListeners();
      muatBukuKios();
    }
  }

  void clearTerpilih() {
    _terpilih = null;
    _tidakDitemukan = false;
    muatBukuKios();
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
    if (kios == null) {
      _permintaanBuku++;
      bukuKios = const [];
      memuatBukuKios = false;
      errorBukuKios = null;
      notifyListeners();
      return;
    }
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
    if (koleksiPribadi != null) {
      koleksiPribadi!.toggleKiosTersimpan(kode);
      return;
    }
    if (_disimpan.contains(kode)) {
      _disimpan.remove(kode);
    } else {
      _disimpan.add(kode);
    }
    notifyListeners();
  }
}
