import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/buku_temuan.dart';

/// Item pada halaman Wishlist: bisa berasal dari katalog buku pasar atau catatan buku impian manual.
class WishlistItem {
  final String id;
  final BukuTemuan? buku;
  final String judul;
  final String penulis;
  final String catatan;
  final String perkiraanHarga;
  final String dibuatPada;

  const WishlistItem({
    required this.id,
    this.buku,
    required this.judul,
    this.penulis = '',
    this.catatan = '',
    this.perkiraanHarga = '',
    required this.dibuatPada,
  });

  bool get dariKatalog => buku != null;

  Map<String, dynamic> toJson() => {
        'id': id,
        'judul': judul,
        'penulis': penulis,
        'catatan': catatan,
        'perkiraanHarga': perkiraanHarga,
        'dibuatPada': dibuatPada,
        if (buku != null) 'buku': KoleksiPribadiViewModel.bukuToJson(buku!),
      };

  factory WishlistItem.fromJson(Map<String, dynamic> json) {
    final rawBuku = json['buku'];
    final buku = rawBuku is Map
        ? KoleksiPribadiViewModel.bukuFromJson(Map<String, dynamic>.from(rawBuku))
        : null;
    return WishlistItem(
      id: json['id']?.toString() ?? '',
      buku: buku,
      judul: json['judul']?.toString() ?? buku?.judul ?? '',
      penulis: json['penulis']?.toString() ?? buku?.penulis ?? '',
      catatan: json['catatan']?.toString() ?? '',
      perkiraanHarga: json['perkiraanHarga']?.toString() ?? buku?.harga ?? '',
      dibuatPada: json['dibuatPada']?.toString() ?? '',
    );
  }
}

/// Mengelola Daftar Tersimpan (Bookmark buku & kios) dan Wishlist secara persisten.
class KoleksiPribadiViewModel extends ChangeNotifier {
  static const _keyBukuTersimpan = 'wilis_buku_tersimpan_v1';
  static const _keyKiosTersimpan = 'wilis_kios_tersimpan_v1';
  static const _keyWishlist = 'wilis_wishlist_v1';

  final List<BukuTemuan> _bukuTersimpan = [];
  final List<String> _kiosTersimpan = [];
  final List<WishlistItem> _wishlist = [];
  bool _initialized = false;

  List<BukuTemuan> get bukuTersimpan => List.unmodifiable(_bukuTersimpan);
  List<String> get kiosTersimpan => List.unmodifiable(_kiosTersimpan);
  List<WishlistItem> get wishlist => List.unmodifiable(_wishlist);

  int get totalTersimpan => _bukuTersimpan.length + _kiosTersimpan.length;
  int get totalWishlist => _wishlist.length;

  int get estimasiTotalWishlist {
    var total = 0;
    for (final item in _wishlist) {
      final raw = item.buku?.harga ?? item.perkiraanHarga;
      final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
      if (digits.isNotEmpty) {
        total += int.tryParse(digits) ?? 0;
      }
    }
    return total;
  }

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    try {
      final prefs = await SharedPreferences.getInstance();

      final rawBuku = prefs.getString(_keyBukuTersimpan);
      if (rawBuku != null && rawBuku.isNotEmpty) {
        final list = jsonDecode(rawBuku);
        if (list is List) {
          _bukuTersimpan
            ..clear()
            ..addAll(list
                .whereType<Map>()
                .map((e) => bukuFromJson(Map<String, dynamic>.from(e))));
        }
      }

      final rawKios = prefs.getStringList(_keyKiosTersimpan);
      if (rawKios != null) {
        _kiosTersimpan
          ..clear()
          ..addAll(rawKios);
      }

      final rawWish = prefs.getString(_keyWishlist);
      if (rawWish != null && rawWish.isNotEmpty) {
        final list = jsonDecode(rawWish);
        if (list is List) {
          _wishlist
            ..clear()
            ..addAll(list
                .whereType<Map>()
                .map((e) => WishlistItem.fromJson(Map<String, dynamic>.from(e))));
        }
      }
      notifyListeners();
    } catch (_) {
      // Tetap aman saat dijalankan di lingkungan pengujian tanpa plugin prefs.
    }
  }

  static String bookKey(BukuTemuan b) =>
      '${b.judul.trim().toLowerCase()}|${b.kios.trim().toLowerCase()}';

  bool isBukuTersimpan(BukuTemuan b) {
    final key = bookKey(b);
    return _bukuTersimpan.any((item) => bookKey(item) == key);
  }

  bool isKiosTersimpan(String kode) {
    final norm = kode.trim().toUpperCase();
    return _kiosTersimpan.any((k) => k.toUpperCase() == norm);
  }

  bool isWishlist(BukuTemuan b) {
    final key = bookKey(b);
    return _wishlist.any((item) => item.buku != null && bookKey(item.buku!) == key);
  }

  bool toggleBukuTersimpan(BukuTemuan b) {
    final key = bookKey(b);
    final idx = _bukuTersimpan.indexWhere((item) => bookKey(item) == key);
    final nowSaved = idx < 0;
    if (nowSaved) {
      _bukuTersimpan.insert(0, b);
    } else {
      _bukuTersimpan.removeAt(idx);
    }
    notifyListeners();
    _persistBukuTersimpan();
    return nowSaved;
  }

  bool toggleKiosTersimpan(String kode) {
    final norm = kode.trim().toUpperCase();
    final idx = _kiosTersimpan.indexWhere((k) => k.toUpperCase() == norm);
    final nowSaved = idx < 0;
    if (nowSaved) {
      _kiosTersimpan.insert(0, kode.trim());
    } else {
      _kiosTersimpan.removeAt(idx);
    }
    notifyListeners();
    _persistKiosTersimpan();
    return nowSaved;
  }

  bool toggleWishlist(BukuTemuan b) {
    final key = bookKey(b);
    final idx = _wishlist.indexWhere(
      (item) => item.buku != null && bookKey(item.buku!) == key,
    );
    final nowAdded = idx < 0;
    if (nowAdded) {
      _wishlist.insert(
        0,
        WishlistItem(
          id: 'cat_${DateTime.now().microsecondsSinceEpoch}',
          buku: b,
          judul: b.judul,
          penulis: b.penulis,
          perkiraanHarga: b.harga,
          dibuatPada: DateTime.now().toIso8601String(),
        ),
      );
    } else {
      _wishlist.removeAt(idx);
    }
    notifyListeners();
    _persistWishlist();
    return nowAdded;
  }

  void tambahWishlistManual({
    required String judul,
    String penulis = '',
    String catatan = '',
    String perkiraanHarga = '',
  }) {
    final cleanJudul = judul.trim();
    if (cleanJudul.isEmpty) return;
    _wishlist.insert(
      0,
      WishlistItem(
        id: 'man_${DateTime.now().microsecondsSinceEpoch}',
        judul: cleanJudul,
        penulis: penulis.trim(),
        catatan: catatan.trim(),
        perkiraanHarga: perkiraanHarga.trim(),
        dibuatPada: DateTime.now().toIso8601String(),
      ),
    );
    notifyListeners();
    _persistWishlist();
  }

  void hapusWishlistById(String id) {
    _wishlist.removeWhere((item) => item.id == id);
    notifyListeners();
    _persistWishlist();
  }

  void bersihkanBukuTersimpan() {
    _bukuTersimpan.clear();
    notifyListeners();
    _persistBukuTersimpan();
  }

  void bersihkanKiosTersimpan() {
    _kiosTersimpan.clear();
    notifyListeners();
    _persistKiosTersimpan();
  }

  void bersihkanWishlist() {
    _wishlist.clear();
    notifyListeners();
    _persistWishlist();
  }

  Future<void> _persistBukuTersimpan() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _keyBukuTersimpan,
        jsonEncode(_bukuTersimpan.map(bukuToJson).toList()),
      );
    } catch (_) {}
  }

  Future<void> _persistKiosTersimpan() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_keyKiosTersimpan, _kiosTersimpan);
    } catch (_) {}
  }

  Future<void> _persistWishlist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _keyWishlist,
        jsonEncode(_wishlist.map((e) => e.toJson()).toList()),
      );
    } catch (_) {}
  }

  static Map<String, dynamic> bukuToJson(BukuTemuan b) => {
        'gambar': b.gambar,
        'gambarUrl': b.gambarUrl,
        'info': b.info,
        'stokTersedia': b.stokTersedia,
        'judul': b.judul,
        'penulis': b.penulis,
        'harga': b.harga,
        'kios': b.kios,
        'kategori': b.kategori,
        'penerbit': b.penerbit,
        'tahunTerbit': b.tahunTerbit,
        'jumlahHalaman': b.jumlahHalaman,
        'kondisi': b.kondisi,
        'rating': b.rating,
        'jumlahUlasan': b.jumlahUlasan,
        'jumlahTerjual': b.jumlahTerjual,
        'namaToko': b.namaToko,
        'pemilikToko': b.pemilikToko,
        'lokasiToko': b.lokasiToko,
        'jamBuka': b.jamBuka,
        'ringkasan': b.ringkasan,
        'catatanToko': b.catatanToko,
        'fotoPenjual': b.fotoPenjual,
        'galeri': b.galeri,
      };

  static BukuTemuan bukuFromJson(Map<String, dynamic> m) => BukuTemuan(
        gambar: m['gambar']?.toString() ?? 'assets/images/kategori_8.png',
        gambarUrl: m['gambarUrl']?.toString(),
        info: m['info']?.toString() ?? '',
        stokTersedia: m['stokTersedia']?.toString() ?? 'Tidak dicantumkan',
        judul: m['judul']?.toString() ?? '',
        penulis: m['penulis']?.toString() ?? '',
        harga: m['harga']?.toString() ?? '',
        kios: m['kios']?.toString() ?? '',
        kategori: m['kategori']?.toString() ?? 'Novel & Sastra Klasik',
        penerbit: m['penerbit']?.toString() ?? 'Tidak dicantumkan',
        tahunTerbit: m['tahunTerbit']?.toString() ?? 'Tidak dicantumkan',
        jumlahHalaman: m['jumlahHalaman']?.toString() ?? 'Tidak dicantumkan',
        kondisi: m['kondisi']?.toString() ?? 'Tidak dicantumkan',
        rating: m['rating']?.toString() ?? '4.9',
        jumlahUlasan: m['jumlahUlasan']?.toString() ?? '48',
        jumlahTerjual: m['jumlahTerjual']?.toString() ?? '120+ Terjual di Wilis',
        namaToko: m['namaToko']?.toString() ?? 'Tidak dicantumkan',
        pemilikToko: m['pemilikToko']?.toString() ?? 'Tidak dicantumkan',
        lokasiToko: m['lokasiToko']?.toString() ?? 'Tidak dicantumkan',
        jamBuka: m['jamBuka']?.toString() ?? '08.30 - 18.00',
        ringkasan: m['ringkasan']?.toString() ?? 'Tidak dicantumkan',
        catatanToko: m['catatanToko']?.toString() ??
            'Silakan tanyakan ketersediaan dan kondisi buku langsung kepada penjual.',
        fotoPenjual: m['fotoPenjual']?.toString() ?? 'assets/images/avatar_default.jpg',
        galeri: m['galeri'] is List
            ? (m['galeri'] as List).map((e) => e.toString()).toList()
            : const [],
      );
}
