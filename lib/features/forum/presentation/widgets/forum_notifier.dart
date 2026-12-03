import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/notifications/fcm_push_service.dart';
import '../../../auth/presentation/viewmodels/auth_viewmodel.dart';
import '../../data/datasources/forum_remote_datasource.dart';
import '../../domain/entities/post_forum.dart';
import 'forum_push.dart';
import 'notifikasi_popup.dart';

/// Memeriksa topik forum baru setiap 10 detik selama aplikasi terbuka.
class ForumNotifier {
  ForumNotifier._();

  /// Topik baru yang belum dilihat (null = tidak ada).
  static final baru = ValueNotifier<PostForum?>(null);

  /// Topik yang diminta untuk dibuka lewat "Lihat Postingan".
  static final diminta = ValueNotifier<PostForum?>(null);

  static Timer? _timer;
  static int? _idTerakhir;
  static bool _memeriksa = false;
  static bool _popupTerbuka = false;

  static void mulai() {
    if (_timer != null) return;
    _periksa();
    _timer = Timer.periodic(const Duration(seconds: 10), (_) => _periksa());
  }

  static Future<void> _periksa() async {
    if (_memeriksa) return;
    _memeriksa = true;
    try {
      final posts = await Injection.get<ForumRemoteDataSource>().getPosts();
      final sebelumnya = _idTerakhir;
      var terbesar = sebelumnya ?? 0;
      PostForum? terbaru;
      final user = Injection.get<AuthViewModel>().currentUser;

      for (final post in posts) {
        final id = post.id ?? 0;
        if (post.status != 'disetujui' || id <= (sebelumnya ?? 0)) continue;
        if (id > terbesar) terbesar = id;
        final milikSendiri = !kDebugMode && user.isLoggedIn && post.nama == user.nama;
        if (!milikSendiri && id > (terbaru?.id ?? 0)) terbaru = post;
      }

      if (!FcmPushService.aktif) {
        try {
          await ForumPush.periksaBalasan(
            Injection.get<ForumRemoteDataSource>(),
            posts,
            user.isLoggedIn ? user.nama : null,
          );
        } catch (e) {
          debugPrint('[BalasanForum] pemeriksaan balasan gagal: $e');
        }
      }

      _idTerakhir = terbesar;
      await ForumPush.catat(
        terbesar,
        sebelumnya == null ? null : terbaru,
        user.isLoggedIn ? user.nama : null,
      );
      // Pemeriksaan pertama hanya mencatat topik yang sudah ada.
      if (sebelumnya != null && terbaru != null) baru.value = terbaru;
    } catch (_) {
      // Gangguan jaringan sementara diabaikan, dicoba lagi nanti.
    } finally {
      _memeriksa = false;
    }
  }

  static Future<void> tampilkan(BuildContext context) async {
    final post = baru.value;
    if (post == null || _popupTerbuka) return;
    _popupTerbuka = true;
    final lihat = await showNotifikasiPopup(
      context,
      nama: post.nama,
      waktu: post.waktu,
      isi: post.judul.isEmpty ? post.isi : '${post.judul} - ${post.isi}',
      fotoUrl: post.avatar.startsWith('https://') ? post.avatar : null,
    );
    _popupTerbuka = false;
    baru.value = null;
    if (lihat) diminta.value = post;
  }
}
