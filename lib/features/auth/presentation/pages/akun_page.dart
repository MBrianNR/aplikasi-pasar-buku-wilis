import 'package:flutter/material.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/foto_lokal.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../buku/presentation/pages/pendaftaran_toko_page.dart';
import '../../../buku/presentation/pages/wishlist_page.dart';
import '../../../buku/presentation/viewmodels/koleksi_pribadi_viewmodel.dart';
import 'edit_akun_page.dart';
import 'halaman_menu_akun_page.dart';
import '../viewmodels/auth_viewmodel.dart';
import '../../../main_shell/presentation/pages/main_shell.dart';

/// Halaman akun dengan profil dan menu bantuan pengguna.
class AkunPage extends StatelessWidget {
  const AkunPage({super.key});

  Future<void> _keluar(BuildContext context) async {
    final authVm = Injection.get<AuthViewModel>();
    await authVm.logout();
    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const MainShell()),
      (_) => false,
    );
  }

  void _pesanMenu(BuildContext context, String judul) {
    pesan(context, '$judul belum tersedia di aplikasi.');
  }

  void _bukaHalamanMenu(BuildContext context, String judul) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => HalamanMenuAkunPage(judul: judul)),
    );
  }

  Widget _menuItem(
    BuildContext context, {
    required IconData ikon,
    required String judul,
    Color? iconColor,
    Widget? trailing,
    VoidCallback? onTap,
  }) =>
      SizedBox(
        height: 52,
        child: InkWell(
          onTap: onTap ?? () => _pesanMenu(context, judul),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(children: [
              Icon(ikon, size: 20, color: iconColor ?? AppColors.ink),
              const SizedBox(width: 18),
              Expanded(
                child: Text(
                  judul,
                  style: sans(14, weight: FontWeight.w700, color: AppColors.ink),
                ),
              ),
              if (trailing != null) trailing,
            ]),
          ),
        ),
      );

  Widget _pemisah() => const Padding(
        padding: EdgeInsets.symmetric(horizontal: 20),
        child: Divider(height: 16, color: AppColors.slate200),
      );

  @override
  Widget build(BuildContext context) {
    final authVm = Injection.get<AuthViewModel>();
    final koleksi = Injection.tryGet<KoleksiPribadiViewModel>();

    return ListenableBuilder(
      listenable: koleksi != null ? Listenable.merge([authVm, koleksi]) : authVm,
      builder: (context, _) {
        final user = authVm.currentUser;
        final wishCount = koleksi?.totalWishlist ?? 0;
        return Column(children: [
          const WilisHeader(title: 'Akun'),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 12, 20, 18),
                  child: Row(children: [
                    ClipOval(
                      child: authVm.fotoProfilPath != null
                          ? fotoLokal(authVm.fotoProfilPath!, width: 64, height: 64, fit: BoxFit.cover)
                          : user.fotoProfilUrl != null
                              ? Image.network(user.fotoProfilUrl!, width: 64, height: 64, fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => _avatarFallback())
                              : _avatarFallback(),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(user.nama, style: sans(15, weight: FontWeight.w800, color: AppColors.ink)),
                          if (user.email.isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Text(
                              user.email,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: sans(12.5, color: AppColors.muted),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ]),
                ),
                _menuItem(
                  context,
                  ikon: wishCount > 0 ? Icons.favorite : Icons.favorite_border,
                  iconColor: wishCount > 0 ? AppColors.like : AppColors.ink,
                  judul: 'Wishlist',
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (wishCount > 0)
                        Pill(
                          '$wishCount buku',
                          background: const Color(0xFFFFE4E6),
                          foreground: AppColors.like,
                          fontSize: 10.5,
                        ),
                      const SizedBox(width: 6),
                      const Icon(Icons.chevron_right,
                          size: 18, color: AppColors.muted),
                    ],
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const WishlistPage()),
                  ),
                ),
                _menuItem(
                  context,
                  ikon: Icons.person_outline,
                  judul: 'Akun',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => EditAkunPage(authVm: authVm)),
                  ),
                ),
                _pemisah(),
                _menuItem(
                  context,
                  ikon: Icons.info_outline,
                  judul: 'Info Berbelanja',
                  onTap: () => _bukaHalamanMenu(context, 'Info Berbelanja'),
                ),
                _menuItem(
                  context,
                  ikon: Icons.arrow_circle_right_outlined,
                  judul: 'Syarat & Ketentuan',
                  onTap: () => _bukaHalamanMenu(context, 'Syarat & Ketentuan'),
                ),
                _menuItem(
                  context,
                  ikon: Icons.verified_user_outlined,
                  judul: 'Kebijakan Privasi',
                  onTap: () => _bukaHalamanMenu(context, 'Kebijakan Privasi'),
                ),
                _pemisah(),
                _menuItem(
                  context,
                  ikon: Icons.store_outlined,
                  judul: 'Toko Saya',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const TokoSayaGatePage()),
                  ),
                ),
                _pemisah(),
                _menuItem(
                  context,
                  ikon: Icons.logout,
                  judul: 'Keluar Akun',
                  onTap: () => _keluar(context),
                ),
                const SizedBox(height: 28),
                Center(
                  child: Text('Versi 1.0.0 (1)', style: sans(12, color: const Color(0xFF94A3B8))),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ]);
      },
    );
  }

  Widget _avatarFallback() => Image.asset(
        'assets/images/avatar_default.jpg',
        width: 64,
        height: 64,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Container(
          width: 64,
          height: 64,
          color: AppColors.sky100,
          alignment: Alignment.center,
          child: const Icon(Icons.person, color: Colors.white, size: 40),
        ),
      );
}
