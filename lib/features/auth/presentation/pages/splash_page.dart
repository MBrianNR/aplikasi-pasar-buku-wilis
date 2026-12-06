import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../main_shell/presentation/pages/main_shell.dart';
import '../viewmodels/auth_viewmodel.dart';

/// Splash screen bertema Liquid Glass dengan sketsa Tugu Malang,
/// bilah loading animasi, dan 3 bola aksen yang mengorbit mulus
/// mengikuti progres pemuatan aplikasi.
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});
  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> with SingleTickerProviderStateMixin {
  late final AnimationController _progres;

  @override
  void initState() {
    super.initState();
    _progres = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    )
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed) _keDashboard();
      })
      ..forward();
  }

  Future<void> _keDashboard() async {
    if (!mounted) return;
    await Injection.get<AuthViewModel>().ready;
    if (!mounted) return;
    Navigator.of(context).pushReplacement(PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 420),
      pageBuilder: (_, __, ___) => const MainShell(),
      transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
    ));
  }

  @override
  void dispose() {
    _progres.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenW = MediaQuery.sizeOf(context).width;
    final pillW = math.min(screenW - 44, 322.0);

    return Scaffold(
      body: Stack(children: [
        // Latar belakang gradien biru lembut khas Pasar Buku Wilis
        Positioned.fill(
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFFDDE8FF),
                  Color(0xFFEEF3FF),
                  Color(0xFFF8FAFF),
                  Color(0xFFE6EDFC),
                ],
                stops: [0.0, 0.34, 0.58, 1.0],
              ),
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.36),
                  radius: 0.9,
                  colors: [
                    Colors.white.withValues(alpha: 0.85),
                    Colors.white.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
        ),
        // Sketsa garis Tugu Malang & kolam teratai bertinta gradasi biru
        Positioned.fill(
          child: IgnorePointer(
            child: Opacity(
              opacity: 0.36,
              child: ShaderMask(
                blendMode: BlendMode.srcIn,
                shaderCallback: (bounds) => const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF2646CD), Color(0xFF2A5FCB), Color(0xFF2B84C9)],
                  stops: [0.0, 0.55, 1.0],
                ).createShader(bounds),
                child: Image.asset(
                  'assets/images/sketsa_tugu_malang.png',
                  fit: BoxFit.cover,
                  alignment: Alignment.center,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),
            ),
          ),
        ),
        SafeArea(
          child: AnimatedBuilder(
            animation: _progres,
            builder: (context, _) {
              final raw = _progres.value;
              final intro = const Cubic(0.16, 1.0, 0.3, 1.0).transform((raw / 0.22).clamp(0.0, 1.0));
              // Kurva progres bertahap namun tetap kontinu mulus dari 0.0 (kiri) ke 1.0 (kanan).
              final staged = (raw - 0.042 * math.sin(4 * math.pi * raw)).clamp(0.0, 1.0);
              final progress = Curves.easeInOut.transform(staged);
              final orbitTheta = progress * 2 * math.pi;

              return SizedBox.expand(
                child: Column(children: [
                  const Spacer(flex: 6),
                  // Kartu logo Liquid Glass di tengah atas
                  Opacity(
                    opacity: (intro * 1.15).clamp(0.0, 1.0),
                    child: Transform.scale(
                      scale: 0.88 + 0.12 * intro,
                      child: _KartuKaca(
                        width: 116,
                        height: 116,
                        radius: 34,
                        child: Center(
                          child: Image.asset(
                            'assets/images/logo_wilis_glass.png',
                            width: 90,
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => Image.asset('assets/images/logo.png', width: 90),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const Spacer(flex: 5),
                  // Kapsul loading Liquid Glass dengan 3 bola aksen yang berputar mengikuti progres
                  Transform.translate(
                    offset: Offset(0, 16 * (1 - intro)),
                    child: Opacity(
                      opacity: (intro * 1.2).clamp(0.0, 1.0),
                      child: _KapsulLoadingBerputar(
                        pillW: pillW,
                        progress: progress,
                        orbitTheta: orbitTheta,
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                ]),
              );
            },
          ),
        ),
      ]),
    );
  }
}

/// Panel kapsul Liquid Glass bawah + 3 lingkaran aksen berwarna yang mengorbit halus
/// di belakang kaca mengikuti progres pemuatan.
class _KapsulLoadingBerputar extends StatelessWidget {
  final double pillW;
  final double progress;
  final double orbitTheta;

  const _KapsulLoadingBerputar({
    required this.pillW,
    required this.progress,
    required this.orbitTheta,
  });

  static const double _pillH = 110;
  static const double _orbMarginX = 24;
  static const double _orbMarginY = 26;

  @override
  Widget build(BuildContext context) {
    final areaW = pillW + _orbMarginX * 2;
    final areaH = _pillH + _orbMarginY * 2;
    final cx = areaW / 2;
    final cy = areaH / 2;
    final rx = pillW * 0.47;
    final ry = _pillH * 0.48;

    return SizedBox(
      width: areaW,
      height: areaH,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          // 3 bola aksen warna lembut yang mengorbit halus mengelilingi kapsul
          _OrbBerputar(
            orbKey: const ValueKey('splash_orb_pink'),
            size: 62,
            colors: const [Color(0xFFF7B2D4), Color(0xFFB98AF0)],
            opacity: 0.86,
            cx: cx,
            cy: cy,
            rx: rx,
            ry: ry,
            angle: -math.pi * 0.86 + orbitTheta,
          ),
          _OrbBerputar(
            orbKey: const ValueKey('splash_orb_cyan'),
            size: 54,
            colors: const [Color(0xFF67D6EA), Color(0xFF2B84C9)],
            opacity: 0.86,
            cx: cx,
            cy: cy,
            rx: rx,
            ry: ry,
            angle: math.pi * 0.14 + orbitTheta,
          ),
          _OrbBerputar(
            orbKey: const ValueKey('splash_orb_royal'),
            size: 42,
            colors: const [Color(0xFF6D8BFF), Color(0xFF2646CD)],
            opacity: 0.82,
            cx: cx,
            cy: cy,
            rx: rx * 0.85,
            ry: ry * 1.05,
            angle: math.pi * 0.54 + orbitTheta,
          ),
          // Kapsul kaca buram yang membiaskan warna bola aksen saat melintas di belakangnya
          _KartuKaca(
            width: pillW,
            height: _pillH,
            radius: 52,
            padding: const EdgeInsets.fromLTRB(28, 20, 28, 17),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _BilahProgresKaca(progress: progress),
                const SizedBox(height: 15),
                Text(
                  'Pasar Buku Wilis',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: sans(
                    17,
                    weight: FontWeight.w700,
                    color: const Color(0xFF12206B),
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Jalan Simpang Wilis Indah • Malang',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: sans(
                    12,
                    weight: FontWeight.w500,
                    color: const Color(0xFF3A4E9E),
                    letterSpacing: 0.1,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OrbBerputar extends StatelessWidget {
  final Key orbKey;
  final double size;
  final List<Color> colors;
  final double opacity;
  final double cx;
  final double cy;
  final double rx;
  final double ry;
  final double angle;

  const _OrbBerputar({
    required this.orbKey,
    required this.size,
    required this.colors,
    required this.opacity,
    required this.cx,
    required this.cy,
    required this.rx,
    required this.ry,
    required this.angle,
  });

  @override
  Widget build(BuildContext context) {
    final x = cx + math.cos(angle) * rx - size / 2;
    final y = cy + math.sin(angle) * ry - size / 2;
    return Positioned(
      left: x,
      top: y,
      child: Opacity(
        opacity: opacity,
        child: Container(
          key: orbKey,
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: colors,
              transform: GradientRotation(angle),
            ),
            boxShadow: [
              BoxShadow(
                color: colors.last.withValues(alpha: 0.34),
                blurRadius: 22,
                spreadRadius: 2,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BilahProgresKaca extends StatelessWidget {
  final double progress;
  const _BilahProgresKaca({required this.progress});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 10,
      padding: const EdgeInsets.all(1),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.38),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: Colors.white.withValues(alpha: 0.78)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF142882).withValues(alpha: 0.14),
            blurRadius: 2,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final maxW = constraints.maxWidth;
            final clamped = progress.clamp(0.0, 1.0);
            final fillW = maxW * clamped;
            final tipSolid = clamped <= 0.85 ? 0.0 : (clamped - 0.85) / 0.15;
            final tipColor = Color.lerp(
              const Color(0xFF2B84C9).withValues(alpha: 0.24),
              const Color(0xFF2B84C9).withValues(alpha: 0.94),
              tipSolid,
            )!;
            return Align(
              alignment: Alignment.centerLeft,
              child: SizedBox(
                key: const ValueKey('splash_loading_fill'),
                width: fillW,
                height: 8,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: Stack(children: [
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              const Color(0xFF2646CD).withValues(alpha: 0.95),
                              const Color(0xFF2B84C9).withValues(alpha: 0.88),
                              tipColor,
                            ],
                            stops: const [0.0, 0.62, 1.0],
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 0,
                      height: 3.5,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.white.withValues(alpha: 0.65),
                              Colors.white.withValues(alpha: 0.0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ]),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _KartuKaca extends StatelessWidget {
  final double width;
  final double height;
  final double radius;
  final EdgeInsetsGeometry? padding;
  final Widget child;

  const _KartuKaca({
    required this.width,
    required this.height,
    required this.radius,
    required this.child,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1E3CA0).withValues(alpha: 0.16),
            blurRadius: 34,
            offset: const Offset(0, 16),
          ),
          BoxShadow(
            color: const Color(0xFF142882).withValues(alpha: 0.09),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 26, sigmaY: 26),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.white.withValues(alpha: 0.52),
                  Colors.white.withValues(alpha: 0.22),
                  Colors.white.withValues(alpha: 0.36),
                ],
                stops: const [0.0, 0.46, 1.0],
              ),
              border: Border.all(color: Colors.white.withValues(alpha: 0.72), width: 1.15),
            ),
            child: Stack(children: [
              // Kilau spekular di bagian atas permukaan Liquid Glass
              Positioned(
                left: 14,
                right: 14,
                top: 3,
                height: height * 0.38,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(radius),
                        bottom: const Radius.elliptical(140, 28),
                      ),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.white.withValues(alpha: 0.62),
                          Colors.white.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: padding ?? EdgeInsets.zero,
                child: child,
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
