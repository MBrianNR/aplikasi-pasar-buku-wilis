import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/api_exception.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../main_shell/presentation/pages/main_shell.dart';
import '../viewmodels/auth_viewmodel.dart';
import '../widgets/auth_field.dart';
import '../widgets/eye_toggle.dart';
import '../widgets/google_g.dart';
import '../widgets/google_web_button.dart';
import 'daftar_page.dart';

/// Masuk ke aplikasi.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key, this.returnToCaller = false});
  final bool returnToCaller;
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _sandi = TextEditingController();
  bool _lihat = false;
  bool _googleLoading = false;
  StreamSubscription<String>? _googleWebSub;

  @override
  void initState() {
    super.initState();
    // Di web, tombol Google dirender oleh Google dan hasilnya datang lewat stream.
    if (kIsWeb) {
      _googleWebSub = Injection.get<AuthViewModel>().googleWebTokens.listen(
        _masukGoogleWeb,
        onError: (Object e) {
          if (!mounted || e is LoginDibatalkanException) return;
          pesan(context, e.toString());
        },
      );
    }
  }

  @override
  void dispose() {
    _googleWebSub?.cancel();
    _email.dispose();
    _sandi.dispose();
    super.dispose();
  }

  /// Web: tombol Google resmi (iframe dari Google). Google hanya mengizinkan
  /// tinggi 40px dan lebar maksimal 400px, jadi tombol lain disamakan dengannya.
  Widget _tombolGoogleWeb() => _lebarTombolWeb(
        LayoutBuilder(
          builder: (context, c) => SizedBox(
            height: _tinggiTombolWeb,
            child: Center(
              child: _googleLoading
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2.4),
                    )
                  : renderGoogleWebButton(width: c.maxWidth),
            ),
          ),
        ),
      );

  void _selesaiMasuk() {
    if (widget.returnToCaller) {
      Navigator.of(context).pop(true);
      return;
    }
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const MainShell()),
      (_) => false,
    );
  }

  Future<void> _masuk() async {
    if (!_form.currentState!.validate()) return;
    final authVm = Injection.get<AuthViewModel>();
    final berhasil = await authVm.login(_email.text, _sandi.text);
    if (!mounted) return;
    if (berhasil) {
      _selesaiMasuk();
    } else {
      pesan(context, authVm.errorMessage ?? 'Tidak dapat masuk. Periksa kembali data akun.');
    }
  }

  Future<void> _masukGoogle() async {
    if (_googleLoading) return;
    setState(() => _googleLoading = true);
    final authVm = Injection.get<AuthViewModel>();
    final berhasil = await authVm.loginWithGoogle();
    if (!mounted) return;
    setState(() => _googleLoading = false);
    if (berhasil) {
      _selesaiMasuk();
      return;
    }
    // errorMessage null = pengguna hanya membatalkan pilihan akun.
    final galat = authVm.errorMessage;
    if (galat != null) pesan(context, galat);
  }

  Future<void> _masukGoogleWeb(String idToken) async {
    if (_googleLoading) return;
    setState(() => _googleLoading = true);
    final authVm = Injection.get<AuthViewModel>();
    final berhasil = await authVm.loginWithGoogleToken(idToken);
    if (!mounted) return;
    setState(() => _googleLoading = false);
    if (berhasil) {
      _selesaiMasuk();
      return;
    }
    final galat = authVm.errorMessage;
    if (galat != null) pesan(context, galat);
  }

  Future<void> _bukaDaftar() async {
    final terdaftar = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const DaftarPage()),
    );
    if (!mounted || terdaftar != true) return;
    _selesaiMasuk();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Column(children: [
            const FormHeader(title: 'Masuk'),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 36, 20, 24),
                child: Form(
                  key: _form,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    const Center(child: WilisLogo(width: 142)),
                    const SizedBox(height: 32),
                    AuthField(
                      controller: _email,
                      hint: 'Email',
                      keyboardType: TextInputType.emailAddress,
                      action: TextInputAction.next,
                      suffix: const Icon(Icons.mail_outline, color: AppColors.muted, size: 22),
                      validator: (v) {
                        final t = (v ?? '').trim();
                        if (t.isEmpty) return 'Email wajib diisi';
                        if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(t)) return 'Format email belum benar';
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    AuthField(
                      controller: _sandi,
                      hint: 'Kata Sandi',
                      obscure: !_lihat,
                      action: TextInputAction.done,
                      onSubmitted: (_) => _masuk(),
                      suffix: EyeToggle(visible: _lihat, onTap: () => setState(() => _lihat = !_lihat)),
                      validator: (v) => (v == null || v.length < 6) ? 'Kata sandi minimal 6 karakter' : null,
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => pesan(context, 'Pemulihan kata sandi belum tersedia di prototipe.'),
                        child: Text('Lupa Kata Sandi', style: sans(12.5, weight: FontWeight.w700, color: AppColors.primaryDark)),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primaryDark.withAlpha(60),
                            blurRadius: 12,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: PrimaryButton(text: 'Masuk', color: AppColors.primaryDark, onPressed: _masuk),
                    ),
                    const SizedBox(height: 18),
                    Row(children: [
                      const Expanded(child: Divider()),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text('Atau', style: sans(12.5, color: AppColors.muted)),
                      ),
                      const Expanded(child: Divider()),
                    ]),
                    const SizedBox(height: 18),
                    if (kIsWeb)
                      // Web: tombol resmi Google (hasilnya ditangkap di initState).
                      _tombolGoogleWeb()
                    else
                      _TombolSosial(
                        onTap: _googleLoading ? null : _masukGoogle,
                        leading: _googleLoading
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(strokeWidth: 2.4),
                              )
                            : const GoogleG(size: 22),
                        text: 'Masuk dengan Google',
                      ),
                    const SizedBox(height: 12),
                    _lebarTombolWeb(
                      _TombolSosial(
                        onTap: () => pesan(context, 'Login dengan akun kios/WhatsApp belum tersedia. Silakan masuk menggunakan email dan kata sandi.'),
                        leading: Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(color: AppColors.sky200, borderRadius: BorderRadius.circular(8)),
                          child: const Icon(Icons.storefront, size: 16, color: AppColors.primaryDark),
                        ),
                        text: 'Masuk dengan Akun Kios / WhatsApp',
                        // Di web tinggi & bentuknya disamakan dengan tombol Google (40px, pill).
                        height: kIsWeb ? _tinggiTombolWeb : 48,
                        radius: kIsWeb ? _tinggiTombolWeb / 2 : 14,
                      ),
                    ),
                    const SizedBox(height: 28),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text('Belum punya akun? ', style: sans(14, color: AppColors.body)),
                        GestureDetector(
                          onTap: _bukaDaftar,
                          child: Text('Daftar', style: sans(14, weight: FontWeight.w800, color: AppColors.primaryDark)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.verified_user_outlined, size: 14, color: AppColors.muted),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            'Akses Terpercaya Pengunjung & Paguyuban Kios Wilis',
                            textAlign: TextAlign.center,
                            style: sans(10.5, color: AppColors.muted),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Jl. Simpang Wilis Indah, Gading Kasri, Klojen, Kota Malang',
                      textAlign: TextAlign.center,
                      style: sans(9.5, color: const Color(0xFF94A3B8)),
                    ),
                  ]),
                ),
              ),
            ),
          ]),
        ),
      );
}

const double _tinggiTombolWeb = 40;
const double _lebarMaksTombolWeb = 400;

/// Di web, batasi lebar tombol sosial (maks 400px, tengah) supaya sama dengan
/// lebar maksimal tombol Google. Di Android/iOS tidak mengubah apa pun.
Widget _lebarTombolWeb(Widget child) => kIsWeb
    ? Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _lebarMaksTombolWeb),
          child: SizedBox(width: double.infinity, child: child),
        ),
      )
    : child;

class _TombolSosial extends StatelessWidget {
  final VoidCallback? onTap;
  final Widget leading;
  final String text;
  final double height;
  final double radius;
  const _TombolSosial({
    required this.onTap,
    required this.leading,
    required this.text,
    this.height = 48,
    this.radius = 14,
  });

  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        child: OutlinedButton(
          onPressed: onTap,
          style: OutlinedButton.styleFrom(
            side: const BorderSide(color: AppColors.slate200),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius)),
            foregroundColor: AppColors.ink,
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            leading,
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                text,
                overflow: TextOverflow.ellipsis,
                style: sans(14.5, weight: FontWeight.w600, color: AppColors.ink),
              ),
            ),
          ]),
        ),
      );
}
