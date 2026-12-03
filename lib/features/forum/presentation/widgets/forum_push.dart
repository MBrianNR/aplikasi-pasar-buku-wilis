import 'dart:convert';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import '../../../auth/data/datasources/auth_remote_datasource.dart';
import '../../data/datasources/forum_remote_datasource.dart';
import '../../domain/entities/post_forum.dart';
import '../../../chat/presentation/widgets/chat_push.dart';
import 'forum_notifier.dart';

const _tugas = 'cek_forum';
const _tugasCepat = 'cek_forum_cepat';
const _kunciId = 'forum_id_terakhir';
const _kunciNama = 'forum_nama_saya';

/// Dijalankan Android di latar belakang, walaupun aplikasi ditutup.
@pragma('vm:entry-point')
void forumCallbackDispatcher() {
  Workmanager().executeTask((_, __) async {
    WidgetsFlutterBinding.ensureInitialized();
    DartPluginRegistrant.ensureInitialized();
    await _cekForumLatarBelakang();
    await ForumPush._siapkanPlugin();
    await ChatPush.periksaLatarBelakang();
    return true;
  });
}

Future<void> _cekForumLatarBelakang() async {
  try {
    final posts = await ForumRemoteDataSource(AuthRemoteDataSourceImpl()).getPosts();
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    final terakhir = prefs.getInt(_kunciId);
    final namaSaya = prefs.getString(_kunciNama);

    await ForumPush._siapkanPlugin();
    var terbesar = terakhir ?? 0;
    for (final post in posts) {
      final id = post.id ?? 0;
      if (post.status != 'disetujui' || id <= (terakhir ?? 0)) continue;
      if (id > terbesar) terbesar = id;
      if (terakhir != null && (kDebugMode || post.nama != namaSaya)) {
        await ForumPush._tampilkan(post);
      }
    }
    await prefs.setInt(_kunciId, terbesar);
  } catch (e) {
    debugPrint('Cek forum gagal: $e');
  }
}

/// Notifikasi forum di status bar HP (khusus Android).
class ForumPush with WidgetsBindingObserver {
  ForumPush._();

  static final _pengamat = ForumPush._();

  static final _plugin = FlutterLocalNotificationsPlugin();
  static Future<void>? _siap;
  static bool _peluncuranDicek = false;

  static bool get _android =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Dipanggil sekali saat aplikasi dibuka.
  static Future<void> siapkan() => _siap ??= _mulai();

  static Future<void> _mulai() async {
    if (!_android) return;
    try {
      await _siapkanPlugin();
      await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      await Workmanager().initialize(forumCallbackDispatcher);
      WidgetsBinding.instance.addObserver(_pengamat);
      await Workmanager().registerPeriodicTask(
        _tugas,
        _tugas,
        frequency: const Duration(minutes: 15), // batas minimum Android
        constraints: Constraints(networkType: NetworkType.connected),
        existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
      );
    } catch (e) {
      debugPrint('Notifikasi forum tidak aktif: $e');
    }
    await _mulaiLayananLatarBelakang();
  }

  /// Layanan latar belakang (notifikasi kecil yang menetap) agar aplikasi tidak
  /// dibekukan Android saat dipindah ke recent apps. Dengan begitu pemeriksaan
  /// chat dan forum tiap 10 detik tetap jalan dan notifikasi langsung muncul.
  static Future<void> _mulaiLayananLatarBelakang() async {
    try {
      await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.startForegroundService(
            77,
            'Pasar Buku Wilis',
            'Memantau pesan chat dan forum',
            notificationDetails: const AndroidNotificationDetails(
              'layanan',
              'Layanan Latar Belakang',
              channelDescription: 'Menjaga notifikasi chat dan forum tetap tepat waktu',
              importance: Importance.low,
              priority: Priority.low,
              ongoing: true,
              showWhen: false,
            ),
            startType: AndroidServiceStartType.startSticky,
            foregroundServiceTypes: {
              AndroidServiceForegroundType.foregroundServiceTypeDataSync,
            },
          );
    } catch (e) {
      debugPrint('Layanan latar belakang gagal: $e');
    }
  }

  /// Saat aplikasi ditinggalkan/ditutup, jadwalkan satu pemeriksaan cepat
  /// (sekitar 1 menit) agar tidak menunggu siklus 15 menit.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.paused && state != AppLifecycleState.detached) return;
    Workmanager()
        .registerOneOffTask(
          _tugasCepat,
          _tugas,
          initialDelay: const Duration(minutes: 1),
          constraints: Constraints(networkType: NetworkType.connected),
          existingWorkPolicy: ExistingWorkPolicy.replace,
        )
        .catchError((Object e) => debugPrint('Jadwal cepat gagal: $e'));
  }

  static Future<void> _siapkanPlugin() => _plugin.initialize(
        const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        ),
        onDidReceiveNotificationResponse: (r) => _buka(r.payload),
      );

  static void _buka(String? payload) {
    if (payload != null && payload.startsWith('chat:')) {
      try {
        ChatPush.diminta.value =
            Map<String, dynamic>.from(jsonDecode(payload.substring(5)) as Map);
      } catch (_) {}
      return;
    }
    final id = int.tryParse(payload ?? '');
    if (id == null) return;
    ForumNotifier.diminta.value = PostForum(
      id: id,
      nama: 'Forum',
      waktu: '',
      isi: '',
      avatar: 'assets/images/avatar_default.jpg',
    );
  }

  /// Membuka topik jika aplikasi dijalankan dengan mengetuk notifikasi.
  static Future<void> cekPeluncuran() async {
    if (!_android || _peluncuranDicek) return;
    _peluncuranDicek = true;
    try {
      await siapkan();
      final detail = await _plugin.getNotificationAppLaunchDetails();
      if (detail?.didNotificationLaunchApp ?? false) {
        _buka(detail!.notificationResponse?.payload);
      }
    } catch (e) {
      debugPrint('Gagal membuka dari notifikasi: $e');
    }
  }

  /// Mencatat topik yang sudah terdeteksi saat aplikasi masih hidup, dan
  /// memunculkan notifikasi jika aplikasi sedang tidak di layar.
  static Future<void> catat(int idTerbesar, PostForum? terbaru, String? namaSaya) async {
    if (!_android) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      final terakhir = prefs.getInt(_kunciId) ?? 0;
      if (namaSaya != null) await prefs.setString(_kunciNama, namaSaya);
      if (idTerbesar <= terakhir) return;
      await prefs.setInt(_kunciId, idTerbesar);

      final diLayar = WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
      if (terbaru != null && !diLayar) {
        await siapkan();
        await _tampilkan(terbaru);
      }
    } catch (e) {
      debugPrint('Notifikasi forum gagal: $e');
    }
  }

  /// Notifikasi umum (dipakai chat).
  static Future<void> tampilkanKustom({
    required int id,
    required String judul,
    required String isi,
    required String payload,
    required String channelId,
    required String channelNama,
    required String channelDeskripsi,
  }) async {
    if (!_android) return;
    await _siapkanPlugin(); // aman dipanggil dari pekerja latar belakang
    await _plugin.show(
      id,
      judul,
      isi,
      NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          channelNama,
          channelDescription: channelDeskripsi,
          importance: Importance.high,
          priority: Priority.high,
          category: AndroidNotificationCategory.message,
          visibility: NotificationVisibility.public,
          styleInformation: BigTextStyleInformation(isi),
        ),
      ),
      payload: payload,
    );
  }

  static Future<void> _tampilkan(PostForum post) => _plugin.show(
        post.id ?? 0,
        '${post.nama} membuat topik baru',
        post.judul.isEmpty ? post.isi : post.judul,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'forum',
            'Forum Diskusi',
            channelDescription: 'Topik baru di Forum Diskusi Wilis',
            importance: Importance.high,
            priority: Priority.high,
            category: AndroidNotificationCategory.message,
            visibility: NotificationVisibility.public,
            ticker: 'Topik baru di Forum Wilis',
          ),
        ),
        payload: '${post.id}',
      );
}
