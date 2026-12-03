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
import '../../../../core/notifications/fcm_push_service.dart';
import 'forum_notifier.dart';

const _tugas = 'cek_forum';
const _tugasCepat = 'cek_forum_cepat';
const _kunciId = 'forum_id_terakhir';
const _kunciNama = 'forum_nama_saya';
const _kunciBalasan = 'forum_jumlah_balasan';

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
    if (!FcmPushService.aktif) {
      await ForumPush.periksaBalasan(ForumRemoteDataSource(AuthRemoteDataSourceImpl()), posts, namaSaya);
    }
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
  static bool _fcmAktif = false;

  static bool get _android =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Dipanggil sekali saat aplikasi dibuka.
  static Future<void> siapkan({bool fcmAktif = false}) {
    _fcmAktif = _fcmAktif || fcmAktif;
    return _siap ??= _mulai();
  }

  static Future<void> _mulai() async {
    if (!_android) return;
    try {
      await _siapkanPlugin();
      await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(const AndroidNotificationChannel(
            'chat',
            'Pesan Chat',
            description: 'Pesan dari penjual atau pembeli',
            importance: Importance.high,
          ));
      await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(const AndroidNotificationChannel(
            'forum_balasan_v2',
            'Balasan Forum',
            description: 'Balasan baru pada topik forum',
            importance: Importance.high,
          ));
      await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      if (!_fcmAktif) {
        await Workmanager().initialize(forumCallbackDispatcher);
        WidgetsBinding.instance.addObserver(_pengamat);
        await Workmanager().registerPeriodicTask(
          _tugas,
          _tugas,
          frequency: const Duration(minutes: 15), // batas minimum Android
          constraints: Constraints(networkType: NetworkType.connected),
          existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
        );
      } else {
        await Workmanager().cancelByUniqueName(_tugas);
        await Workmanager().cancelByUniqueName(_tugasCepat);
      }
    } catch (e) {
      debugPrint('Notifikasi forum tidak aktif: $e');
    }
    if (!_fcmAktif) await _mulaiLayananLatarBelakang();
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

  static bool _samaNama(String? a, String? b) =>
      (a ?? '').trim().toLowerCase() == (b ?? '').trim().toLowerCase();

  /// Memberi tahu saat ada orang lain membalas topik milikmu, atau topik
  /// orang lain yang pernah kamu balas. Dipakai oleh pemeriksaan di dalam
  /// aplikasi dan oleh pekerja latar belakang.
  ///
  /// Topik milikmu selalu dicek langsung lewat daftar balasannya (tidak
  /// bergantung pada angka `komentar` di daftar topik). Topik orang lain
  /// hanya dicek kalau angka `komentar`-nya bertambah.
  static Future<void> periksaBalasan(
    ForumRemoteDataSource sumber,
    List<PostForum> posts,
    String? namaSaya,
  ) async {
    if (!_android || namaSaya == null || namaSaya.trim().isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    final pertamaKali = !prefs.containsKey(_kunciBalasan);
    Map<String, dynamic> lama = {};
    try {
      lama = Map<String, dynamic>.from(jsonDecode(prefs.getString(_kunciBalasan) ?? '{}') as Map);
    } catch (_) {}

    final baru = <String, int>{};
    var topikSendiri = 0;
    for (final post in posts) {
      final id = post.id;
      if (id == null) continue;
      final sebelumnya = (lama['$id'] as num?)?.toInt() ?? 0;
      final milikSaya = _samaNama(post.nama, namaSaya);
      baru['$id'] = post.komentar;

      // Topik sendiri: selalu dicek (maks. 20 topik). Topik lain: hanya jika
      // jumlah komentarnya naik dan ini bukan pemeriksaan pertama.
      final perluCek = milikSaya
          ? topikSendiri++ < 20
          : (!pertamaKali && post.komentar > sebelumnya);
      if (!perluCek) continue;

      try {
        final balasan = await sumber.getReplies(id);
        baru['$id'] = balasan.length;
        if (pertamaKali || balasan.length <= sebelumnya) continue;

        final terlibat = milikSaya ||
            balasan.take(sebelumnya).any((b) => _samaNama(b.nama, namaSaya));
        final dariOrangLain = balasan
            .skip(sebelumnya)
            .where((b) => !_samaNama(b.nama, namaSaya))
            .toList();
        debugPrint('[BalasanForum] topik $id: total=${balasan.length} '
            'sebelumnya=$sebelumnya terlibat=$terlibat '
            'dariOrangLain=${dariOrangLain.length} saya="$namaSaya"');
        if (!terlibat || dariOrangLain.isEmpty) continue;

        final terbaru = dariOrangLain.last;
        final judul = post.judul.isEmpty
            ? (milikSaya ? 'topikmu' : 'diskusi')
            : '"${post.judul}"';
        await tampilkanKustom(
          id: 200000 + id,
          judul: '${terbaru.nama} membalas $judul',
          isi: dariOrangLain.length > 1
              ? '${terbaru.isi}  (${dariOrangLain.length} balasan baru)'
              : terbaru.isi,
          payload: '$id',
          channelId: 'forum_balasan_v2',
          channelNama: 'Balasan Forum',
          channelDeskripsi: 'Balasan baru pada topik forum milikmu atau yang kamu ikuti',
        );
      } catch (e) {
        debugPrint('[BalasanForum] cek balasan topik $id gagal: $e');
        baru['$id'] = sebelumnya; // coba lagi pada pemeriksaan berikutnya
      }
    }
    await prefs.setString(_kunciBalasan, jsonEncode(baru));

    // Bantu mencari penyebab: tidak ada topik yang namanya cocok dengan akun.
    if (topikSendiri == 0 && _namaDilaporkan != namaSaya) {
      _namaDilaporkan = namaSaya;
      final namaDiServer = posts.map((p) => p.nama).toSet().take(8).toList();
      debugPrint('[BalasanForum] tidak ada topik atas nama "$namaSaya". '
          'Nama penulis di server: $namaDiServer');
    }
  }

  static String? _namaDilaporkan;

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
