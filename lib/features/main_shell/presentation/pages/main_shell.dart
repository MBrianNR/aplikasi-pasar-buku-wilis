import 'package:flutter/material.dart';

import '../../../../core/widgets/common_widgets.dart';
import '../../../../core/di/injection.dart';
import '../../../auth/presentation/pages/akun_page.dart';
import '../../../auth/presentation/pages/login_page.dart';
import '../../../auth/presentation/viewmodels/auth_viewmodel.dart';
import '../../../buku/presentation/pages/beranda_page.dart';
import '../../../buku/presentation/pages/kategori_page.dart';
import '../../../chat/data/datasources/chat_remote_datasource.dart';
import '../../../chat/presentation/pages/chat_online_pages.dart';
import '../../../chat/presentation/widgets/chat_push.dart';
import '../../../forum/presentation/pages/forum_page.dart';
import '../../../forum/presentation/widgets/forum_notifier.dart';
import '../../../forum/presentation/widgets/forum_push.dart';
import '../../../kios/domain/entities/kios.dart';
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

  @override
  void initState() {
    super.initState();
    ForumNotifier.baru.addListener(_adaTopikBaru);
    ForumNotifier.diminta.addListener(_keForum);
    ForumNotifier.mulai();
    ChatPush.diminta.addListener(_keChat);
    ChatPush.mulai(Injection.get<ChatRemoteDataSource>());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (ChatPush.diminta.value != null) {
        _keChat();
      } else if (ForumNotifier.diminta.value != null) {
        _keForum();
      } else {
        ForumPush.cekPeluncuran();
      }
    });
  }

  @override
  void dispose() {
    ForumNotifier.baru.removeListener(_adaTopikBaru);
    ForumNotifier.diminta.removeListener(_keForum);
    ChatPush.diminta.removeListener(_keChat);
    super.dispose();
  }

  void _adaTopikBaru() {
    if (mounted) ForumNotifier.tampilkan(context);
  }

  void _keChat() {
    final row = ChatPush.diminta.value;
    if (!mounted || row == null) return;
    ChatPush.diminta.value = null;
    final halamanIni = ModalRoute.of(context);
    Navigator.of(context).popUntil((route) => route == halamanIni);
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => ChatOnlinePage(
        kios: Kios(
          kode: '${row['kios_id'] ?? ''}',
          nama: '${row['nama_toko'] ?? 'Toko'}',
          pemilik: '${row['nama_lawan'] ?? 'Pengunjung'}',
          spesialisasi: const [],
          jumlahArsip: '0',
          buka: true,
        ),
        conversationId: int.tryParse('${row['id']}'),
        avatarUrl: row['foto_lawan'] as String?,
        lawanNamaToko: row['nama_toko_lawan'] as String?,
        lawanKodeKios: row['kios_lawan_id'] as String?,
      ),
    ));
  }

  void _keForum() {
    if (!mounted || ForumNotifier.diminta.value == null) return;
    final halamanIni = ModalRoute.of(context);
    Navigator.of(context).popUntil((route) => route == halamanIni);
    setState(() => _tab = NavTab.forum);
  }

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
          child: ClipRect(
            child: _TransisiTab(
              index: _tab,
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
          ),
        ),
        bottomNavigationBar: WilisBottomNav(index: _tab, onTap: _ke),
      );
}

/// Animasi geser + pudar setiap kali tab berganti. Isi tiap tab tidak
/// dibuat ulang, jadi posisi scroll tetap tersimpan.
class _TransisiTab extends StatefulWidget {
  final int index;
  final Widget child;
  const _TransisiTab({required this.index, required this.child});

  @override
  State<_TransisiTab> createState() => _TransisiTabState();
}

class _TransisiTabState extends State<_TransisiTab>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animasi = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
    value: 1,
  );
  late final CurvedAnimation _kurva =
      CurvedAnimation(parent: _animasi, curve: Curves.easeOutCubic);

  /// 1 = halaman masuk dari kanan, -1 = dari kiri.
  double _arah = 1;

  @override
  void didUpdateWidget(_TransisiTab lama) {
    super.didUpdateWidget(lama);
    if (widget.index != lama.index) {
      _arah = widget.index > lama.index ? 1 : -1;
      _animasi.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _kurva.dispose();
    _animasi.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _kurva,
        child: widget.child,
        builder: (_, child) => Opacity(
          opacity: _kurva.value,
          child: FractionalTranslation(
            translation: Offset(_arah * 0.2 * (1 - _kurva.value), 0),
            child: child,
          ),
        ),
      );
}
