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
    Color? iconBg,
    BorderRadius? borderRadius,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    final radius = borderRadius ?? BorderRadius.circular(22);
    return Material(
      color: AppColors.surfaceCard,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: const BorderSide(color: AppColors.outlineSoft),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap ?? () => _pesanMenu(context, judul),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          child: Row(children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: iconBg ?? AppColors.surfaceContainer,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(ikon, size: 20, color: iconColor ?? AppColors.primaryDark),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                judul,
                style: sans(14.5, weight: FontWeight.w700, color: AppColors.ink),
              ),
            ),
            if (trailing != null)
              trailing
            else
              const Icon(Icons.chevron_right_rounded, size: 20, color: AppColors.muted),
          ]),
        ),
      ),
    );
  }

  Widget _grupMenu(List<Widget> items) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          children: [
            for (var i = 0; i < items.length; i++) ...[
              items[i],
              if (i < items.length - 1) const SizedBox(height: 3),
            ],
          ],
        ),
      );

  static const _topTileRadius = BorderRadius.vertical(top: Radius.circular(24), bottom: Radius.circular(8));
  static const _midTileRadius = BorderRadius.all(Radius.circular(8));
  static const _botTileRadius = BorderRadius.vertical(top: Radius.circular(8), bottom: Radius.circular(24));

  @override
  Widget build(BuildContext context) {
    final authVm = Injection.get<AuthViewModel>();
    final koleksi = Injection.tryGet<KoleksiPribadiViewModel>();

    return ListenableBuilder(
      listenable: koleksi != null ? Listenable.merge([authVm, koleksi]) : authVm,
      builder: (context, _) {
        final user = authVm.currentUser;
        final wishCount = koleksi?.totalWishlist ?? 0;
        final bawahAman = 110 + MediaQuery.paddingOf(context).bottom;
        return Column(children: [
          const WilisHeader(title: 'Akun'),
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(0, 14, 0, bawahAman),
              children: [
                LiquidGlassBox(
                  enableBlur: false,
                  radius: 28,
                  margin: const EdgeInsets.fromLTRB(16, 0, 16, 18),
                  padding: const EdgeInsets.all(16),
                  borderColor: Colors.white.withValues(alpha: 0.94),
                  child: Row(children: [
                    Container(
                      padding: const EdgeInsets.all(2.5),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.sky200, width: 2),
                      ),
                      child: ClipOval(
                        child: authVm.fotoProfilPath != null
                            ? fotoLokal(authVm.fotoProfilPath!, width: 64, height: 64, fit: BoxFit.cover)
                            : user.fotoProfilUrl != null
                                ? Image.network(user.fotoProfilUrl!, width: 64, height: 64, fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => _avatarFallback())
                                : _avatarFallback(),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(user.nama, style: sans(16.5, weight: FontWeight.w800, color: AppColors.ink)),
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
                    Container(
                      width: 34,
                      height: 34,
                      decoration: const BoxDecoration(
                        color: AppColors.surfaceContainer,
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        padding: EdgeInsets.zero,
                        tooltip: 'Edit profil',
                        icon: const Icon(Icons.edit_outlined, size: 17, color: AppColors.primaryDark),
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => EditAkunPage(authVm: authVm)),
                        ),
                      ),
                    ),
                  ]),
                ),
                _grupMenu([
                  _menuItem(
                    context,
                    ikon: wishCount > 0 ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                    iconColor: wishCount > 0 ? AppColors.like : AppColors.primaryDark,
                    iconBg: wishCount > 0 ? const Color(0xFFFFE4E6) : AppColors.surfaceContainer,
                    borderRadius: _topTileRadius,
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
                        const Icon(Icons.chevron_right_rounded,
                            size: 20, color: AppColors.muted),
                      ],
                    ),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const WishlistPage()),
                    ),
                  ),
                  _menuItem(
                    context,
                    ikon: Icons.person_outline_rounded,
                    borderRadius: _botTileRadius,
                    judul: 'Akun',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => EditAkunPage(authVm: authVm)),
                    ),
                  ),
                ]),
                const SizedBox(height: 14),
                _grupMenu([
                  _menuItem(
                    context,
                    ikon: Icons.info_outline_rounded,
                    borderRadius: _topTileRadius,
                    judul: 'Info Berbelanja',
                    onTap: () => _bukaHalamanMenu(context, 'Info Berbelanja'),
                  ),
                  _menuItem(
                    context,
                    ikon: Icons.description_outlined,
                    borderRadius: _midTileRadius,
                    judul: 'Syarat & Ketentuan',
                    onTap: () => _bukaHalamanMenu(context, 'Syarat & Ketentuan'),
                  ),
                  _menuItem(
                    context,
                    ikon: Icons.verified_user_outlined,
                    borderRadius: _botTileRadius,
                    judul: 'Kebijakan Privasi',
                    onTap: () => _bukaHalamanMenu(context, 'Kebijakan Privasi'),
                  ),
                ]),
                const SizedBox(height: 14),
                _grupMenu([
                  _menuItem(
                    context,
                    ikon: Icons.storefront_outlined,
                    iconColor: AppColors.primaryDark,
                    iconBg: AppColors.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(24),
                    judul: 'Toko Saya',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const TokoSayaGatePage()),
                    ),
                  ),
                ]),
                const SizedBox(height: 14),
                _grupMenu([
                  _menuItem(
                    context,
                    ikon: Icons.logout_rounded,
                    iconColor: const Color(0xFFDC2626),
                    iconBg: const Color(0xFFFEE2E2),
                    borderRadius: BorderRadius.circular(24),
                    judul: 'Keluar Akun',
                    onTap: () => _keluar(context),
                  ),
                ]),
                const SizedBox(height: 22),
                const Center(
                  child: Pill(
                    'Versi 1.0.0 (1)',
                    background: AppColors.surfaceContainer,
                    foreground: AppColors.muted,
                    fontSize: 11.5,
                    weight: FontWeight.w600,
                    letterSpacing: 0,
                  ),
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
