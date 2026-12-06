import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../di/injection.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../../features/buku/domain/entities/buku_temuan.dart';
import '../../features/buku/presentation/pages/tersimpan_page.dart';
import '../../features/buku/presentation/viewmodels/koleksi_pribadi_viewmodel.dart';
import '../../features/chat/presentation/pages/chat_online_pages.dart' show ChatNotificationsBell;

/// Logo Pasar Buku Wilis (aset hasil potong dari desain).
class WilisLogo extends StatelessWidget {
  final double width;
  const WilisLogo({super.key, this.width = 140});
  @override
  Widget build(BuildContext context) => Image.asset(
        'assets/images/logo.png',
        width: width,
        fit: BoxFit.contain,
        semanticLabel: 'Logo Pasar Buku Wilis',
      );
}

/// Header halaman utama: logo + judul serif + ikon simpan & notifikasi.
class WilisHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final double titleSize;
  const WilisHeader({super.key, required this.title, this.subtitle, this.titleSize = 20});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(bottom: BorderSide(color: AppColors.slate200)),
        ),
        child: Row(children: [
          const WilisLogo(width: 44),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(title, style: serif(titleSize), maxLines: 1, overflow: TextOverflow.ellipsis),
              if (subtitle != null)
                Text(
                  subtitle!,
                  style: sans(10, weight: FontWeight.w700, color: AppColors.primary, letterSpacing: 0.8),
                ),
            ]),
          ),
          const WilisBookmarkButton(),
          const ChatNotificationsBell(),
        ]),
      );
}

/// Tombol ikon Bookmark pada header yang menampilkan jumlah item tersimpan dan membuka TersimpanPage.
class WilisBookmarkButton extends StatelessWidget {
  const WilisBookmarkButton({super.key});

  @override
  Widget build(BuildContext context) {
    final koleksi = Injection.tryGet<KoleksiPribadiViewModel>();
    if (koleksi == null) {
      return IconButton(
        tooltip: 'Tersimpan',
        icon: const Icon(Icons.bookmark_border, color: AppColors.ink),
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const TersimpanPage()),
        ),
      );
    }
    return ListenableBuilder(
      listenable: koleksi,
      builder: (context, _) {
        final count = koleksi.totalTersimpan;
        return IconButton(
          tooltip: 'Tersimpan ($count)',
          icon: Stack(
            clipBehavior: Clip.none,
            children: [
              Icon(
                count > 0 ? Icons.bookmark : Icons.bookmark_border,
                color: count > 0 ? AppColors.primary : AppColors.ink,
              ),
              if (count > 0)
                Positioned(
                  right: -5,
                  top: -4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 4.5, vertical: 1),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: Colors.white, width: 1.2),
                    ),
                    child: Text(
                      count > 99 ? '99+' : '$count',
                      style: sans(8.5,
                          weight: FontWeight.w800, color: Colors.white),
                    ),
                  ),
                ),
            ],
          ),
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const TersimpanPage()),
          ),
        );
      },
    );
  }
}

/// Tombol hati kecil mengambang untuk menambah/menghapus buku ke Wishlist dari kartu buku.
class WishlistHeartButton extends StatelessWidget {
  final BukuTemuan buku;
  const WishlistHeartButton({super.key, required this.buku});

  @override
  Widget build(BuildContext context) {
    final koleksi = Injection.tryGet<KoleksiPribadiViewModel>();
    if (koleksi == null) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: koleksi,
      builder: (context, _) {
        final liked = koleksi.isWishlist(buku);
        return Material(
          color: Colors.white.withValues(alpha: 0.92),
          shape: const CircleBorder(
            side: BorderSide(color: AppColors.sky200),
          ),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () {
              final now = koleksi.toggleWishlist(buku);
              pesan(
                context,
                now
                    ? '"${buku.judul}" ditambahkan ke Wishlist.'
                    : '"${buku.judul}" dihapus dari Wishlist.',
              );
            },
            child: Padding(
              padding: const EdgeInsets.all(5),
              child: Icon(
                liked ? Icons.favorite : Icons.favorite_border,
                size: 16,
                color: liked ? AppColors.like : AppColors.muted,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Header halaman form (Masuk / Daftar): tombol kembali + judul.
class FormHeader extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  const FormHeader({super.key, required this.title});

  @override
  Size get preferredSize => const Size.fromHeight(56);

  @override
  Widget build(BuildContext context) => Container(
        height: 56,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(bottom: BorderSide(color: AppColors.slate200)),
        ),
        child: Row(children: [
          IconButton(
            tooltip: 'Kembali',
            icon: const Icon(Icons.arrow_back, color: AppColors.ink),
            onPressed: () => Navigator.maybePop(context),
          ),
          const SizedBox(width: 4),
          Text(title, style: sans(18, weight: FontWeight.w700, color: AppColors.ink)),
        ]),
      );
}

/// Judul bagian: ikon kecil + teks serif.
class SectionTitle extends StatelessWidget {
  final IconData icon;
  final String text;
  const SectionTitle({super.key, required this.icon, required this.text});
  @override
  Widget build(BuildContext context) => Row(children: [
        Icon(icon, color: AppColors.primary, size: 22),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: serif(20, color: AppColors.primaryDark))),
      ]);
}

/// Label kecil berbentuk pil.
class Pill extends StatelessWidget {
  final String text;
  final Color background, foreground;
  final IconData? icon;
  final double fontSize;
  final FontWeight weight;
  final double letterSpacing;
  const Pill(
    this.text, {
    super.key,
    this.background = AppColors.sky100,
    this.foreground = AppColors.primary,
    this.icon,
    this.fontSize = 11,
    this.weight = FontWeight.w700,
    this.letterSpacing = 0.3,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(20)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: fontSize + 3, color: foreground), const SizedBox(width: 4)],
          Flexible(
            child: Text(
              text,
              style: sans(fontSize, weight: weight, color: foreground, letterSpacing: letterSpacing),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ]),
      );
}

/// Kartu lembut biru muda dengan border tipis.
class SoftCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final Color borderColor;
  final double radius;
  final double borderWidth;
  const SoftCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color = AppColors.sky50,
    this.borderColor = AppColors.sky200,
    this.radius = 20,
    this.borderWidth = 1,
  });

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: padding,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: borderColor, width: borderWidth),
        ),
        child: child,
      );
}

/// Kotak ikon kecil (latar biru muda).
class IconBox extends StatelessWidget {
  final IconData? icon;
  final String? letter;
  final double size;
  const IconBox({super.key, this.icon, this.letter, this.size = 40});
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: AppColors.sky100, borderRadius: BorderRadius.circular(12)),
        child: icon != null
            ? Icon(icon, color: AppColors.primary, size: size * 0.55)
            : Text(letter ?? '', style: sans(size * 0.45, weight: FontWeight.w800, color: AppColors.primary)),
      );
}

/// Tombol biru penuh (aksi utama di Denah & Tentang).
class PrimaryButton extends StatelessWidget {
  final String text;
  final IconData? icon;
  final VoidCallback? onPressed;
  final Color color;
  const PrimaryButton({
    super.key,
    required this.text,
    this.icon,
    this.onPressed,
    this.color = AppColors.primary,
  });

  @override
  Widget build(BuildContext context) {
    final style = FilledButton.styleFrom(
      backgroundColor: color,
      disabledBackgroundColor: AppColors.disabled,
      foregroundColor: Colors.white,
      disabledForegroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      textStyle: sans(15, weight: FontWeight.w700),
    );
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: icon == null
          ? FilledButton(onPressed: onPressed, style: style, child: Text(text))
          : FilledButton.icon(
              onPressed: onPressed,
              style: style,
              icon: Icon(icon, size: 18),
              label: Text(text),
            ),
    );
  }
}

OverlayEntry? _activeToastEntry;
VoidCallback? _dismissActiveToast;

/// Pop-up gelembung kapsul frosted glass bergaya iOS dengan animasi masuk & keluar halus.
/// Jika [targetKey] diberikan, ekor gelembung diarahkan tepat ke tombol target tersebut.
void pesan(BuildContext context, String teks, {GlobalKey? targetKey}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) {
    final m = ScaffoldMessenger.maybeOf(context);
    m?.hideCurrentSnackBar();
    m?.showSnackBar(SnackBar(content: Text(teks)));
    return;
  }

  double? targetCenterX;
  double? targetTopY;
  final targetCtx = targetKey?.currentContext;
  if (targetCtx != null) {
    final box = targetCtx.findRenderObject() as RenderBox?;
    if (box != null && box.hasSize) {
      final topLeft = box.localToGlobal(Offset.zero);
      targetCenterX = topLeft.dx + box.size.width / 2;
      targetTopY = topLeft.dy;
    }
  }

  _dismissActiveToast?.call();
  _activeToastEntry?.remove();
  _activeToastEntry = null;
  _dismissActiveToast = null;

  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (ctx) => _WilisIosToastOverlay(
      key: ValueKey('${teks}_${DateTime.now().microsecondsSinceEpoch}'),
      teks: teks,
      targetCenterX: targetCenterX,
      targetTopY: targetTopY,
      onRegisterDismiss: (fn) => _dismissActiveToast = fn,
      onFinished: () {
        if (_activeToastEntry == entry) {
          _activeToastEntry = null;
          _dismissActiveToast = null;
        }
        if (entry.mounted) entry.remove();
      },
    ),
  );
  _activeToastEntry = entry;
  overlay.insert(entry);
}

/// Dialog popup dengan latar blur dan animasi spring masuk/keluar ala iOS.
Future<T?> showWilisDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: 'Tutup dialog',
    barrierColor: Colors.transparent,
    transitionDuration: const Duration(milliseconds: 360),
    transitionBuilder: (ctx, anim, secondaryAnim, child) {
      final springIn = CurvedAnimation(
        parent: anim,
        curve: const Cubic(0.16, 1.0, 0.3, 1.0),
        reverseCurve: Curves.easeInCubic,
      );
      final fade = CurvedAnimation(
        parent: anim,
        curve: Curves.easeOut,
        reverseCurve: Curves.easeIn,
      );
      return Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: fade,
                builder: (_, __) {
                  final t = fade.value;
                  return BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 10 * t, sigmaY: 10 * t),
                    child: ColoredBox(
                      color: AppColors.ink.withValues(alpha: 0.24 * t),
                    ),
                  );
                },
              ),
            ),
          ),
          FadeTransition(
            opacity: fade,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.04),
                end: Offset.zero,
              ).animate(springIn),
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.88, end: 1.0).animate(springIn),
                child: child,
              ),
            ),
          ),
        ],
      );
    },
    pageBuilder: (ctx, _, __) => builder(ctx),
  );
}

class _WilisIosToastOverlay extends StatefulWidget {
  final String teks;
  final double? targetCenterX;
  final double? targetTopY;
  final ValueChanged<VoidCallback> onRegisterDismiss;
  final VoidCallback onFinished;

  const _WilisIosToastOverlay({
    super.key,
    required this.teks,
    this.targetCenterX,
    this.targetTopY,
    required this.onRegisterDismiss,
    required this.onFinished,
  });

  @override
  State<_WilisIosToastOverlay> createState() => _WilisIosToastOverlayState();
}

class _WilisIosToastOverlayState extends State<_WilisIosToastOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          widget.onFinished();
        }
      });
    widget.onRegisterDismiss(_dismissEarly);
    _ctrl.forward();
  }

  void _dismissEarly() {
    if (_closing || !mounted) return;
    _closing = true;
    if (_ctrl.value < 0.84) {
      _ctrl.animateTo(
        1.0,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeInCubic,
      );
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final screenW = media.size.width;
    final screenH = media.size.height;
    final maxBubbleW = (screenW - 28).clamp(160.0, 360.0);

    final textStyle = sans(
      13.5,
      weight: FontWeight.w700,
      color: Colors.white,
      height: 1.35,
      letterSpacing: 0.1,
    );
    final tp = TextPainter(
      text: TextSpan(text: widget.teks, style: textStyle),
      textDirection: TextDirection.ltr,
      maxLines: 3,
    )..layout(maxWidth: maxBubbleW - 48);
    final bubbleW = (tp.width + 50).clamp(140.0, maxBubbleW);

    final targetX = widget.targetCenterX;
    final bubbleLeft = targetX != null
        ? (targetX - bubbleW / 2).clamp(14.0, screenW - 14.0 - bubbleW)
        : (screenW - bubbleW) / 2;
    final tailLocalX = targetX != null
        ? (targetX - bubbleLeft).clamp(24.0, bubbleW - 24.0)
        : bubbleW / 2;

    final targetTopY = widget.targetTopY;
    final bottomOffset = targetTopY != null
        ? (screenH - targetTopY + 8).clamp(media.padding.bottom + 12.0, screenH - 120.0)
        : media.viewInsets.bottom + media.padding.bottom + 76;

    final scaleAlignX = ((tailLocalX / bubbleW) * 2 - 1).clamp(-1.0, 1.0);

    return Positioned(
      left: bubbleLeft,
      width: bubbleW,
      bottom: bottomOffset,
      child: IgnorePointer(
        ignoring: _closing,
        child: Material(
          type: MaterialType.transparency,
          child: AnimatedBuilder(
            animation: _ctrl,
            builder: (context, child) {
              final v = _ctrl.value;
              final double opacity;
              final double scale;
              final double dy;

              if (v < 0.16) {
                final t = (v / 0.16).clamp(0.0, 1.0);
                final spring = const Cubic(0.175, 0.885, 0.32, 1.12).transform(t);
                final ease = Curves.easeOutCubic.transform(t);
                opacity = Curves.easeOut.transform((t * 1.4).clamp(0.0, 1.0));
                scale = 0.78 + 0.22 * spring;
                dy = 26.0 * (1.0 - ease);
              } else if (v <= 0.84) {
                opacity = 1.0;
                scale = 1.0;
                dy = 0.0;
              } else {
                final t = ((v - 0.84) / 0.16).clamp(0.0, 1.0);
                final easeIn = Curves.easeInCubic.transform(t);
                opacity = (1.0 - easeIn).clamp(0.0, 1.0);
                scale = 1.0 - 0.14 * easeIn;
                dy = 18.0 * easeIn;
              }

              return Opacity(
                opacity: opacity,
                child: Transform.translate(
                  offset: Offset(0, dy),
                  child: Transform.scale(
                    scale: scale,
                    alignment: Alignment(scaleAlignX, 1.0),
                    child: child,
                  ),
                ),
              );
            },
            child: GestureDetector(
              onTap: _dismissEarly,
              onVerticalDragEnd: (d) {
                if ((d.primaryVelocity ?? 0) > 120) _dismissEarly();
              },
              child: CustomPaint(
                painter: _WilisBubbleShadowPainter(tailLocalX),
                child: ClipPath(
                  clipper: _WilisBubbleClipper(tailLocalX),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                    child: CustomPaint(
                      painter: _WilisBubbleBorderPainter(tailLocalX),
                      child: Container(
                        width: bubbleW,
                        padding: const EdgeInsets.fromLTRB(22, 13, 22, 20),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              const Color(0xFF0EA5E9).withValues(alpha: 0.86),
                              AppColors.primary.withValues(alpha: 0.92),
                            ],
                          ),
                        ),
                        child: Text(
                          widget.teks,
                          textAlign: TextAlign.center,
                          style: textStyle,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Path _buildBubblePath(Size size, double tailX) {
  const tailH = 7.0;
  const tailHalfW = 8.0;
  final bodyH = (size.height - tailH).clamp(1.0, double.infinity);
  final radius = bodyH / 2;
  final cx = tailX.clamp(radius + tailHalfW, size.width - radius - tailHalfW);

  return Path()
    ..moveTo(radius, 0)
    ..lineTo(size.width - radius, 0)
    ..arcToPoint(Offset(size.width - radius, bodyH),
        radius: Radius.circular(radius))
    ..lineTo(cx + tailHalfW, bodyH)
    ..quadraticBezierTo(cx + 2, bodyH + 1, cx, size.height)
    ..quadraticBezierTo(cx - 2, bodyH + 1, cx - tailHalfW, bodyH)
    ..lineTo(radius, bodyH)
    ..arcToPoint(Offset(radius, 0), radius: Radius.circular(radius))
    ..close();
}

class _WilisBubbleClipper extends CustomClipper<Path> {
  final double tailX;
  const _WilisBubbleClipper(this.tailX);

  @override
  Path getClip(Size size) => _buildBubblePath(size, tailX);

  @override
  bool shouldReclip(covariant _WilisBubbleClipper oldClipper) =>
      oldClipper.tailX != tailX;
}

class _WilisBubbleShadowPainter extends CustomPainter {
  final double tailX;
  const _WilisBubbleShadowPainter(this.tailX);

  @override
  void paint(Canvas canvas, Size size) {
    final path = _buildBubblePath(size, tailX);
    canvas.drawShadow(path, AppColors.primary.withValues(alpha: 0.5), 10, true);
  }

  @override
  bool shouldRepaint(covariant _WilisBubbleShadowPainter oldDelegate) =>
      oldDelegate.tailX != tailX;
}

class _WilisBubbleBorderPainter extends CustomPainter {
  final double tailX;
  const _WilisBubbleBorderPainter(this.tailX);

  @override
  void paint(Canvas canvas, Size size) {
    final path = _buildBubblePath(size, tailX);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white.withValues(alpha: 0.55),
          AppColors.sky200.withValues(alpha: 0.25),
        ],
      ).createShader(Offset.zero & size);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _WilisBubbleBorderPainter oldDelegate) =>
      oldDelegate.tailX != tailX;
}

/// Gambar aset dengan sudut membulat.
class RoundedAsset extends StatelessWidget {
  final String asset;
  final double? width, height;
  final double radius;
  final BoxFit fit;
  const RoundedAsset(
    this.asset, {
    super.key,
    this.width,
    this.height,
    this.radius = 12,
    this.fit = BoxFit.cover,
  });
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Image.asset(asset, width: width, height: height, fit: fit),
      );
}

/// Avatar bulat dari aset.
class AvatarAsset extends StatelessWidget {
  final String asset;
  final double size;
  const AvatarAsset(this.asset, {super.key, this.size = 44});
  @override
  Widget build(BuildContext context) => ClipOval(
        child: Image.asset(asset, width: size, height: size, fit: BoxFit.cover),
      );
}

/// Bilah navigasi bawah: Beranda, Kategori, Denah, Forum, Tentang, Akun.
class WilisBottomNav extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  final List<GlobalKey>? tabKeys;
  const WilisBottomNav({super.key, required this.index, required this.onTap, this.tabKeys});

  static const _item = [
    (Icons.home_outlined, Icons.home, 'Beranda'),
    (Icons.menu_book_outlined, Icons.menu_book, 'Kategori'),
    (Icons.map_outlined, Icons.map, 'Denah'),
    (Icons.forum_outlined, Icons.forum, 'Forum'),
    (Icons.info_outline, Icons.info, 'Tentang'),
    (Icons.person_outline, Icons.person, 'Akun'),
  ];

  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.slate200)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 64,
            child: Row(children: [
              for (var i = 0; i < _item.length; i++)
                Expanded(
                  child: InkWell(
                    key: (tabKeys != null && i < tabKeys!.length) ? tabKeys![i] : null,
                    onTap: () => onTap(i),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      AnimatedScale(
                        scale: i == index ? 1.15 : 1,
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeOutBack,
                        child: Icon(
                          i == index ? _item[i].$2 : _item[i].$1,
                          size: 24,
                          color: i == index ? AppColors.primary : AppColors.muted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _item[i].$3,
                        style: sans(
                          10.5,
                          weight: i == index ? FontWeight.w700 : FontWeight.w500,
                          color: i == index ? AppColors.primary : AppColors.muted,
                        ),
                      ),
                      const SizedBox(height: 3),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeOutCubic,
                        width: i == index ? 22 : 0,
                        height: 2.5,
                        decoration: BoxDecoration(
                          color: i == index ? AppColors.primary : Colors.transparent,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ]),
                  ),
                ),
            ]),
          ),
        ),
      );
}
