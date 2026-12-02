import 'package:flutter/material.dart';

import '../../../../core/widgets/common_widgets.dart';
import '../../../../core/di/injection.dart';
import '../../../auth/presentation/pages/akun_page.dart';
import '../../../auth/presentation/pages/login_page.dart';
import '../../../auth/presentation/viewmodels/auth_viewmodel.dart';
import '../../../buku/presentation/pages/beranda_page.dart';
import '../../../buku/presentation/pages/kategori_page.dart';
import '../../../forum/presentation/pages/forum_page.dart';
import '../../../kios/presentation/pages/denah_page.dart';
import '../../../kios/presentation/viewmodels/denah_viewmodel.dart';
import '../../../tentang/presentation/pages/tentang_page.dart';

/// Indeks tab pada bilah navigasi bawah.
class NavTab {
  NavTab._();
  static const beranda = 0;
  static const kategori = 1;
  static const denah = 2;
  static const forum = 3;
  static const tentang = 4;
  static const akun = 5;
}

/// Kerangka utama setelah masuk: 6 tab dengan navigasi bawah.
class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tab = NavTab.beranda;

  void _ke(int i) {
    if (i == NavTab.akun) {
      _bukaAkun();
      return;
    }
    if (i == NavTab.denah) {
      Injection.get<DenahViewModel>().refreshKios();
    }
    setState(() => _tab = i);
  }

  Future<void> _bukaAkun() async {
    final authVm = Injection.get<AuthViewModel>();
    await authVm.ready;
    if (!mounted) return;
    if (authVm.currentUser.isLoggedIn) {
      setState(() => _tab = NavTab.akun);
      return;
    }

    final berhasilMasuk = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const LoginPage(returnToCaller: true)),
    );
    if (!mounted || berhasilMasuk != true) return;
    setState(() => _tab = NavTab.akun);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          bottom: false,
          child: IndexedStack(
            index: _tab,
            children: [
              BerandaPage(onNavigate: _ke),
              KategoriPage(onNavigate: _ke),
              const DenahPage(),
              const ForumPage(),
              const TentangPage(),
              const AkunPage(),
            ],
          ),
        ),
        bottomNavigationBar: WilisBottomNav(index: _tab, onTap: _ke),
      );
}
