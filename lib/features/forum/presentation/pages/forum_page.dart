import 'package:flutter/material.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../auth/presentation/pages/login_page.dart';
import '../../../auth/presentation/viewmodels/auth_viewmodel.dart';
import '../../domain/entities/post_forum.dart';
import '../viewmodels/forum_viewmodel.dart';
import '../widgets/forum_notifier.dart';

class ForumPage extends StatefulWidget {
  const ForumPage({super.key});

  @override
  State<ForumPage> createState() => _ForumPageState();
}

class _ForumPageState extends State<ForumPage> {
  final _vm = Injection.get<ForumViewModel>();

  @override
  void initState() {
    super.initState();
    _vm.muatUlang();
    ForumNotifier.diminta.addListener(_bukaDariNotifikasi);
  }

  @override
  void dispose() {
    ForumNotifier.diminta.removeListener(_bukaDariNotifikasi);
    super.dispose();
  }

  Future<void> _bukaDariNotifikasi() async {
    final diminta = ForumNotifier.diminta.value;
    if (diminta == null) return;
    await _vm.muatUlang();
    if (!mounted) return;
    ForumNotifier.diminta.value = null;
    final cocok = _vm.posts.where((p) => p.id == diminta.id);
    await _bukaTopik(cocok.isEmpty ? diminta : cocok.first);
  }

  Future<AuthViewModel?> _pastikanLogin() async {
    final auth = Injection.get<AuthViewModel>();
    if (auth.currentUser.isLoggedIn) return auth;
    final berhasil = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const LoginPage(returnToCaller: true)),
    );
    if (!mounted || berhasil != true) return null;
    return auth;
  }

  Future<void> _mulaiTopik() async {
    final auth = await _pastikanLogin();
    if (!mounted || auth == null) return;
    final hasil = await showModalBottomSheet<Map<String, String>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _FormTopikBaru(),
    );
    if (!mounted || hasil == null) return;
    try {
      await _vm.buatPost(
        nama: auth.currentUser.nama,
        judul: hasil['judul'] ?? '',
        isi: hasil['isi'] ?? '',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Topik berhasil diterbitkan.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('$error')));
    }
  }

  Future<bool> _kirimBalasan(PostForum topik, String isi) async {
    final auth = await _pastikanLogin();
    if (!mounted || auth == null) return false;
    try {
      await _vm.tambahBalasan(topik, isi: isi);
      return true;
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$error')));
      }
      return false;
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _vm,
        builder: (context, _) => Container(
          color: AppColors.pageSoft,
          child: Column(children: [
            const WilisHeader(title: 'Forum Diskusi'),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _vm.muatUlang,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                  children: [
                    _intro(),
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 50,
                      child: FilledButton.icon(
                        onPressed: _mulaiTopik,
                        icon: const Icon(Icons.add_comment_outlined),
                        label: Text('Memulai Topik Baru',
                            style: sans(14,
                                weight: FontWeight.w700, color: Colors.white)),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primaryDark,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    if (_vm.errorMuat != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Material(
                          color: const Color(0xFFFFF7ED),
                          borderRadius: BorderRadius.circular(12),
                          child: ListTile(
                            dense: true,
                            leading: const Icon(Icons.cloud_off_outlined,
                                color: AppColors.primary),
                            title: Text('Belum tersambung ke forum online.',
                                style: sans(12, color: AppColors.body)),
                            trailing: TextButton(
                                onPressed: _vm.muatUlang,
                                child: const Text('Coba lagi')),
                          ),
                        ),
                      ),
                    if (_vm.sedangMemuat && _vm.posts.isEmpty)
                      const Padding(
                          padding: EdgeInsets.all(28),
                          child: Center(child: CircularProgressIndicator())),
                    if (!(_vm.sedangMemuat && _vm.posts.isEmpty)) ...[
                      Row(children: [
                        Expanded(
                            child: Text('Topik',
                                style: serif(20, color: AppColors.ink))),
                        Text('${_vm.posts.length} topik',
                            style: sans(12, color: AppColors.muted)),
                      ]),
                      const SizedBox(height: 10),
                      if (_vm.posts.isEmpty)
                        const _KosongForum()
                      else
                        for (final topik in _vm.posts)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _KartuTopik(
                                topik: topik, onTap: () => _bukaTopik(topik)),
                          ),
                    ],
                  ],
                ),
              ),
            ),
          ]),
        ),
      );

  Future<void> _bukaTopik(PostForum topik) async {
    if (topik.id != null) {
      try {
        await _vm.muatBalasan(topik);
      } catch (error) {
        if (!mounted) return;
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$error')));
      }
    }
    if (!mounted) return;
    await Navigator.of(context).push<void>(MaterialPageRoute(
      builder: (_) => _HalamanTopik(
          topik: topik, onKirimBalasan: (isi) => _kirimBalasan(topik, isi)),
    ));
  }

  Widget _intro() => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.sky200),
          gradient: const LinearGradient(
              colors: [Color(0xFFE0F2FE), Color(0xFFF1F9FF)]),
        ),
        child: Row(children: [
          const WilisLogo(width: 46),
          const SizedBox(width: 12),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text('Ruang Diskusi Wilis',
                    style: serif(19, color: AppColors.primaryDark)),
                const SizedBox(height: 3),
                Text('Tanya, berbagi temuan, dan diskusikan buku bersama.',
                    style: sans(12, color: AppColors.body)),
              ])),
        ]),
      );
}

class _KartuTopik extends StatelessWidget {
  final PostForum topik;
  final VoidCallback onTap;
  const _KartuTopik({required this.topik, required this.onTap});

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.slate200)),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                _ForumAvatar(path: topik.avatar, size: 38),
                const SizedBox(width: 9),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text(topik.nama,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: sans(13,
                              weight: FontWeight.w700, color: AppColors.ink)),
                      Text(topik.waktu,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: sans(11, color: AppColors.muted)),
                    ])),
                const Icon(Icons.chevron_right, color: AppColors.muted),
              ]),
              const SizedBox(height: 12),
              Text(topik.judul.isEmpty ? 'Diskusi baru' : topik.judul,
                  style:
                      sans(16, weight: FontWeight.w800, color: AppColors.ink)),
              const SizedBox(height: 5),
              Text(topik.isi,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: sans(13, height: 1.45, color: AppColors.body)),
              const SizedBox(height: 12),
              Row(children: [
                const Icon(Icons.chat_bubble_outline,
                    size: 16, color: AppColors.primary),
                const SizedBox(width: 6),
                Text('${topik.komentar} balasan',
                    style: sans(12,
                        weight: FontWeight.w600, color: AppColors.primary)),
                const Spacer(),
                Text('Lihat diskusi',
                    style: sans(12,
                        weight: FontWeight.w700, color: AppColors.primary)),
              ]),
            ]),
          ),
        ),
      );
}

class _HalamanTopik extends StatefulWidget {
  final PostForum topik;
  final Future<bool> Function(String isi) onKirimBalasan;
  const _HalamanTopik({required this.topik, required this.onKirimBalasan});

  @override
  State<_HalamanTopik> createState() => _HalamanTopikState();
}

class _HalamanTopikState extends State<_HalamanTopik> {
  final _balasanController = TextEditingController();
  bool _mengirim = false;

  List<KomentarForum> get _balasan => [
        if (widget.topik.balasan != null) widget.topik.balasan!,
        ...widget.topik.balasanTambahan,
      ];
  Future<void> _kirim() async {
    final isi = _balasanController.text.trim();
    if (isi.isEmpty || _mengirim) return;
    setState(() => _mengirim = true);
    final berhasil = await widget.onKirimBalasan(isi);
    if (!mounted) return;
    if (berhasil) {
      _balasanController.clear();
      setState(() {});
    }
    setState(() => _mengirim = false);
  }

  @override
  void dispose() {
    _balasanController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFFFAF8FF),
        appBar: AppBar(
            title: const Text('Diskusi Topik'),
            backgroundColor: Colors.white,
            foregroundColor: AppColors.ink),
        body: Column(children: [
          Expanded(
              child: ListView(padding: const EdgeInsets.all(16), children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.slate200)),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      _ForumAvatar(path: widget.topik.avatar, size: 38),
                      const SizedBox(width: 9),
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            Text(widget.topik.nama,
                                style: sans(13,
                                    weight: FontWeight.w700,
                                    color: AppColors.ink)),
                            Text(widget.topik.waktu,
                                style: sans(11, color: AppColors.muted)),
                          ]))
                    ]),
                    const SizedBox(height: 12),
                    Text(
                        widget.topik.judul.isEmpty
                            ? 'Diskusi'
                            : widget.topik.judul,
                        style: sans(16,
                            weight: FontWeight.w800, color: AppColors.ink)),
                    const SizedBox(height: 8),
                    Text(widget.topik.isi,
                        style: sans(14, height: 1.55, color: AppColors.body)),
                  ]),
            ),
            const SizedBox(height: 18),
            Text('Balasan (${widget.topik.komentar})',
                style: serif(18, color: AppColors.ink)),
            const SizedBox(height: 10),
            if (_balasan.isEmpty)
              Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14)),
                  child: Text(
                      'Belum ada balasan. Jadilah yang pertama menanggapi topik ini.',
                      style: sans(13, color: AppColors.muted)))
            else
              for (final balasan in _balasan) _KartuBalasan(balasan: balasan),
          ])),
          SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                decoration: const BoxDecoration(
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                          color: Color(0x12000000),
                          blurRadius: 10,
                          offset: Offset(0, -2))
                    ]),
                child: Row(children: [
                  Expanded(
                      child: TextField(
                    controller: _balasanController,
                    minLines: 1,
                    maxLines: 4,
                    textInputAction: TextInputAction.newline,
                    decoration: InputDecoration(
                        hintText: 'Tulis balasan...',
                        filled: true,
                        fillColor: AppColors.slate100,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 11),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: BorderSide.none)),
                  )),
                  const SizedBox(width: 8),
                  SizedBox(
                      width: 44,
                      height: 44,
                      child: FilledButton(
                        onPressed: _mengirim ? null : _kirim,
                        style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primaryDark,
                            padding: EdgeInsets.zero,
                            shape: const CircleBorder()),
                        child: _mengirim
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.white))
                            : const Icon(Icons.send, size: 19),
                      )),
                ]),
              )),
        ]),
      );
}

class _KartuBalasan extends StatelessWidget {
  final KomentarForum balasan;
  const _KartuBalasan({required this.balasan});
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 9),
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: AppColors.slate200)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _ForumAvatar(path: balasan.avatar, size: 36),
          const SizedBox(width: 10),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Row(children: [
                  Expanded(
                      child: Text(balasan.nama,
                          style: sans(13,
                              weight: FontWeight.w700, color: AppColors.ink))),
                  Text(balasan.waktu, style: sans(10, color: AppColors.muted))
                ]),
                if (balasan.kios.isNotEmpty)
                  Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(balasan.kios,
                          style: sans(11, color: AppColors.primary))),
                const SizedBox(height: 6),
                Text(balasan.isi,
                    style: sans(13, height: 1.45, color: AppColors.body)),
              ])),
        ]),
      );
}

class _ForumAvatar extends StatelessWidget {
  final String path;
  final double size;
  const _ForumAvatar({required this.path, required this.size});

  @override
  Widget build(BuildContext context) {
    if (path.startsWith('https://')) {
      return ClipOval(
        child: SizedBox(
          width: size,
          height: size,
          child: Image.network(
            path,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              color: AppColors.sky100,
              alignment: Alignment.center,
              child: const Icon(Icons.person, color: AppColors.primaryDark),
            ),
          ),
        ),
      );
    }
    return AvatarAsset(path, size: size);
  }
}

class _KosongForum extends StatelessWidget {
  const _KosongForum();
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
            color: Colors.white, borderRadius: BorderRadius.circular(16)),
        child: Column(children: [
          const Icon(Icons.forum_outlined, size: 38, color: AppColors.muted),
          const SizedBox(height: 8),
          Text('Belum ada topik diskusi.',
              style: sans(14, weight: FontWeight.w600, color: AppColors.body)),
          Text('Mulai topik baru untuk membuka obrolan.',
              style: sans(12, color: AppColors.muted)),
        ]),
      );
}

class _FormTopikBaru extends StatefulWidget {
  const _FormTopikBaru();
  @override
  State<_FormTopikBaru> createState() => _FormTopikBaruState();
}

class _FormTopikBaruState extends State<_FormTopikBaru> {
  final _judul = TextEditingController();
  final _isi = TextEditingController();

  @override
  void dispose() {
    _judul.dispose();
    _isi.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
        top: false,
        child: Container(
          padding: EdgeInsets.fromLTRB(
              18, 14, 18, 18 + MediaQuery.viewInsetsOf(context).bottom),
          decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
          child: SingleChildScrollView(
              child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Center(
                    child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                            color: AppColors.slate200,
                            borderRadius: BorderRadius.circular(4)))),
                const SizedBox(height: 16),
                Text('Memulai Topik Baru',
                    style: serif(20, color: AppColors.ink)),
                const SizedBox(height: 4),
                Text(
                    'Tulis topik yang ingin dibahas oleh komunitas Pasar Wilis.',
                    style: sans(12, color: AppColors.muted)),
                const SizedBox(height: 14),
                TextField(
                    controller: _judul,
                    textCapitalization: TextCapitalization.sentences,
                    onChanged: (_) => setState(() {}),
                    decoration: _dekorasi('Judul topik')),
                const SizedBox(height: 10),
                TextField(
                    controller: _isi,
                    minLines: 3,
                    maxLines: 6,
                    textCapitalization: TextCapitalization.sentences,
                    onChanged: (_) => setState(() {}),
                    decoration: _dekorasi('Ceritakan topik diskusimu')),
                const SizedBox(height: 14),
                SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: FilledButton.icon(
                      onPressed:
                          _judul.text.trim().isEmpty || _isi.text.trim().isEmpty
                              ? null
                              : () => Navigator.pop(context, {
                                    'judul': _judul.text.trim(),
                                    'isi': _isi.text.trim()
                                  }),
                      icon: const Icon(Icons.add_comment_outlined),
                      label: Text('Mulai Topik',
                          style: sans(14,
                              weight: FontWeight.w700, color: Colors.white)),
                      style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primaryDark,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(13))),
                    )),
              ])),
        ),
      );

  InputDecoration _dekorasi(String hint) => InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: AppColors.sky50,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: const BorderSide(color: AppColors.sky200)),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: const BorderSide(color: AppColors.sky200)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: const BorderSide(color: AppColors.primary, width: 1.4)),
      );
}
