import 'dart:async';
import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config/firebase_mobile_config.dart';
import '../../features/chat/presentation/widgets/chat_push.dart';
import '../../features/forum/domain/entities/post_forum.dart';
import '../../features/forum/presentation/widgets/forum_notifier.dart';
import '../../features/forum/presentation/widgets/forum_push.dart';

/// Menangani push FCM, pendaftaran token perangkat, dan aksi saat notifikasi diketuk.
class FcmPushService {
  FcmPushService._();

  static bool aktif = false;
  static bool _mulai = false;
  static String? _tokenAkun;
  static String? _apiBaseUrl;
  static String? _fcmToken;

  static Future<void> siapkan() async {
    if (_mulai || kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    _mulai = true;
    if (!FirebaseMobileConfig.tersedia) {
      debugPrint('FCM belum aktif: konfigurasi aplikasi Android Firebase belum diisi.');
      return;
    }

    try {
      await Firebase.initializeApp(options: FirebaseMobileConfig.android);
      aktif = true;
      await FirebaseMessaging.instance.requestPermission();
    FirebaseMessaging.onMessage.listen(_pesanDiDepan);
    FirebaseMessaging.onMessageOpenedApp.listen(_pesanDiketuk);
    FirebaseMessaging.instance.onRegistered.listen((token) {
        _fcmToken = token;
        unawaited(_daftarToken());
      });
    await FirebaseMessaging.instance.register();
      await _daftarToken();
      final awal = await FirebaseMessaging.instance.getInitialMessage();
      if (awal != null) _pesanDiketuk(awal);
    } catch (error) {
      aktif = false;
      debugPrint('FCM tidak dapat dimulai: $error');
    }
  }

  /// Dipanggil setelah sesi pengguna tersedia, termasuk saat sesi dipulihkan.
  static Future<void> sesiMasuk(String authToken, String apiBaseUrl) async {
    _tokenAkun = authToken;
    _apiBaseUrl = apiBaseUrl;
    await _daftarToken();
  }

  static Future<void> sesiKeluar() async {
    final authToken = _tokenAkun;
    final baseUrl = _apiBaseUrl;
    final fcmToken = _fcmToken;
    _tokenAkun = null;
    if (authToken == null || baseUrl == null || fcmToken == null) return;
    try {
      await http.delete(
        Uri.parse('$baseUrl/pengunjung/fcm-token'),
        headers: {'Authorization': 'Bearer $authToken', 'Content-Type': 'application/json'},
        body: jsonEncode({'token': fcmToken}),
      ).timeout(const Duration(seconds: 8));
    } catch (_) {
      // Logout lokal tetap berjalan walau server sedang tidak bisa dijangkau.
    }
  }

  static Future<void> _daftarToken() async {
    final token = _tokenAkun;
    final baseUrl = _apiBaseUrl;
    final fcmToken = _fcmToken;
    if (!aktif || token == null || baseUrl == null || fcmToken == null || fcmToken.isEmpty) return;
    try {
      await http.post(
        Uri.parse('$baseUrl/pengunjung/fcm-token'),
        headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json', 'Accept': 'application/json'},
        body: jsonEncode({'token': fcmToken, 'platform': 'android'}),
      ).timeout(const Duration(seconds: 8));
    } catch (error) {
      debugPrint('Token push belum berhasil didaftarkan: $error');
    }
  }

  static Future<void> _pesanDiDepan(RemoteMessage message) async {
    final data = Map<String, dynamic>.from(message.data);
    final notification = message.notification;
    if (notification == null) return;
    final tipe = data['tipe'];
    final id = int.tryParse('${data['id'] ?? ''}');
    final payload = tipe == 'chat'
        ? 'chat:${jsonEncode(data)}'
        : (id == null ? '' : '$id');
    await ForumPush.tampilkanKustom(
      id: message.messageId.hashCode,
      judul: notification.title ?? 'Notifikasi Pasar Buku Wilis',
      isi: notification.body ?? '',
      payload: payload,
      channelId: tipe == 'chat' ? 'chat' : 'forum_balasan_v2',
      channelNama: tipe == 'chat' ? 'Pesan Chat' : 'Balasan Forum',
      channelDeskripsi: tipe == 'chat' ? 'Pesan dari penjual atau pembeli' : 'Balasan topik forum',
    );
  }

  static void _pesanDiketuk(RemoteMessage message) {
    final data = Map<String, dynamic>.from(message.data);
    final tipe = data['tipe'];
    final id = int.tryParse('${data['id'] ?? ''}');
    if (tipe == 'chat') {
      ChatPush.diminta.value = data;
    } else if (tipe == 'forum' && id != null) {
      ForumNotifier.diminta.value = PostForum(
        id: id,
        nama: message.notification?.title ?? 'Forum',
        waktu: '',
        isi: message.notification?.body ?? '',
        avatar: 'assets/images/avatar_default.jpg',
      );
    }
  }
}
