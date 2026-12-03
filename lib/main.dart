import 'dart:async';

import 'package:flutter/material.dart';

import 'core/di/injection.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/pages/splash_page.dart';
import 'features/forum/presentation/widgets/forum_push.dart';
import 'core/notifications/fcm_push_service.dart';

/// Alur layar: Splash Screen -> Beranda. Login diminta saat pengguna hendak
/// membuat postingan forum. Setelah login ada 6 tab utama.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  Injection.init();
  runApp(const WilisApp());
  unawaited(FcmPushService.siapkan().then((_) => ForumPush.siapkan(fcmAktif: FcmPushService.aktif)));
}

class WilisApp extends StatelessWidget {
  const WilisApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Pasar Buku Wilis',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        onGenerateRoute: AppRouter.onGenerateRoute,
        home: const SplashPage(),
      );
}
