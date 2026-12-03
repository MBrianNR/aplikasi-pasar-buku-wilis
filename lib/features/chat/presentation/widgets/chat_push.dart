import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../auth/data/datasources/auth_remote_datasource.dart';
import '../../../forum/presentation/widgets/forum_push.dart';
import '../../../../core/notifications/fcm_push_service.dart';
import '../../data/datasources/chat_remote_datasource.dart';

const _kunciTercatat = 'chat_terakhir_dinotifikasi';

/// Notifikasi pesan chat penjual <-> pembeli. Muncul sebagai notifikasi HP,
/// baik saat aplikasi di luar layar maupun saat masih dibuka.
class ChatPush {
  ChatPush._();

  /// Percakapan yang sedang dibuka di layar (tidak perlu dinotifikasi).
  static final aktif = ValueNotifier<int?>(null);

  /// Percakapan yang diminta dibuka lewat ketukan notifikasi.
  static final diminta = ValueNotifier<Map<String, dynamic>?>(null);

  static Timer? _timer;
  static bool _memeriksa = false;

  /// Memeriksa pesan baru setiap 10 detik selama aplikasi hidup.
  static void mulai(ChatRemoteDataSource api) {
    if (FcmPushService.aktif) return;
    if (_timer != null) return;
    _periksaAman(api);
    _timer = Timer.periodic(const Duration(seconds: 10), (_) => _periksaAman(api));
  }

  static Future<void> _periksaAman(ChatRemoteDataSource api) async {
    if (_memeriksa) return;
    _memeriksa = true;
    try {
      await periksa(api);
    } catch (_) {
      // Belum masuk akun atau jaringan terganggu: coba lagi nanti.
    } finally {
      _memeriksa = false;
    }
  }

  /// Dipakai juga oleh pekerja latar belakang (aplikasi ditutup).
  static Future<void> periksa(ChatRemoteDataSource api) async {
    final rows = await api.daftarPercakapan();
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    final pertamaKali = !prefs.containsKey(_kunciTercatat);
    Map<String, dynamic> lama = {};
    try {
      lama = Map<String, dynamic>.from(jsonDecode(prefs.getString(_kunciTercatat) ?? '{}') as Map);
    } catch (_) {}

    final baru = <String, String>{};
    final diLayar = WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    for (final row in rows) {
      final id = int.tryParse('${row['id']}');
      if (id == null) continue;
      final belumDibaca = int.tryParse('${row['jumlah_belum_dibaca'] ?? 0}') ?? 0;
      final pesan = '${row['pesan_terakhir'] ?? ''}'.trim();
      final tanda = '$belumDibaca|$pesan';
      baru['$id'] = tanda;

      if (pertamaKali || belumDibaca <= 0 || pesan.isEmpty || lama['$id'] == tanda) continue;
      if (diLayar && aktif.value == id) continue; // sedang dibaca di layar chat
      await _tampilkan(id, row, pesan, belumDibaca);
    }
    await prefs.setString(_kunciTercatat, jsonEncode(baru));
  }

  static Future<void> _tampilkan(int id, Map<String, dynamic> row, String pesan, int belumDibaca) {
    final nama = '${row['nama_lawan'] ?? 'Pesan baru'}';
    final toko = '${row['nama_toko_lawan'] ?? ''}'.trim();
    final payload = jsonEncode({
      'id': id,
      'kios_id': row['kios_id'],
      'nama_toko': row['nama_toko'],
      'nama_lawan': row['nama_lawan'],
      'foto_lawan': row['foto_lawan'],
      'nama_toko_lawan': row['nama_toko_lawan'],
      'kios_lawan_id': row['kios_lawan_id'],
    });
    return ForumPush.tampilkanKustom(
      id: 100000 + id,
      judul: toko.isEmpty ? nama : '$nama · $toko',
      isi: belumDibaca > 1 ? '$pesan  ($belumDibaca pesan baru)' : pesan,
      payload: 'chat:$payload',
      channelId: 'chat',
      channelNama: 'Pesan Chat',
      channelDeskripsi: 'Pesan dari penjual atau pembeli',
    );
  }

  /// Untuk pekerja latar belakang.
  static Future<void> periksaLatarBelakang() async {
    try {
      await periksa(ChatRemoteDataSource(AuthRemoteDataSourceImpl()));
    } catch (e) {
      debugPrint('Cek chat gagal: $e');
    }
  }
}
