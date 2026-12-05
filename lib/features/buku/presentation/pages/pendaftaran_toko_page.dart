import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/api_exception.dart';
import '../../../auth/presentation/viewmodels/auth_viewmodel.dart';
import 'toko_saya_page.dart';

const _spesialisasiToko = <String>[
  'Buku Pelajaran', 'Novel & Sastra', 'Buku Langka & Antik', 'Agama & Kitab',
  'Komik', 'Kuliah', 'Kamus', 'Majalah',
];

/// Mengarahkan pemilik akun: pengajuan baru, status verifikasi, atau Toko Saya.
class TokoSayaGatePage extends StatefulWidget {
  const TokoSayaGatePage({super.key});

  @override
  State<TokoSayaGatePage> createState() => _TokoSayaGatePageState();
}

class _TokoSayaGatePageState extends State<TokoSayaGatePage> {
  late Future<Map<String, dynamic>?> _storeFuture;

  @override
  void initState() {
    super.initState();
    _storeFuture = _load();
  }

  Future<Map<String, dynamic>?> _load() async {
    final auth = Injection.get<AuthViewModel>();
    await auth.ready;
    if (!auth.currentUser.isLoggedIn) throw const ApiException('Silakan masuk untuk mengajukan atau mengelola toko.');
    return auth.getCurrentUserUseCase.repository.getMyStore();
  }

  void _reload() => setState(() => _storeFuture = _load());

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>?>(
        future: _storeFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Scaffold(body: Center(child: CircularProgressIndicator()));
          }
          if (snapshot.hasError) {
            return _statusPage(
              context,
              title: 'Toko Saya',
              message: snapshot.error.toString().replaceFirst('Exception: ', ''),
              action: 'Coba lagi', onAction: _reload,
            );
          }
          final store = snapshot.data;
          if (store == null) return PendaftaranTokoPage(onSubmitted: _reload);
          if (store['status'] == 'pending') {
            return _statusPage(
              context,
              title: 'Pengajuan Toko',
              message: 'Pengajuan toko ${store['nama'] ?? ''} sedang menunggu verifikasi Admin Pasar Buku Wilis. Setelah disetujui, halaman Toko Saya akan terbuka di sini.',
              action: 'Periksa status', onAction: _reload,
            );
          }
          return TokoSayaPage(kios: store);
        },
      );

  Widget _statusPage(BuildContext context, {required String title, required String message, required String action, required VoidCallback onAction}) => Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(title: Text(title, style: sans(17, weight: FontWeight.w700)), backgroundColor: Colors.white, foregroundColor: AppColors.ink),
        body: Center(child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(message.startsWith('Pengajuan') ? Icons.hourglass_top_rounded : Icons.storefront_outlined, size: 56, color: AppColors.primary),
            const SizedBox(height: 16),
            Text(message, textAlign: TextAlign.center, style: sans(14, color: AppColors.muted, height: 1.5)),
            const SizedBox(height: 20),
            FilledButton(onPressed: onAction, child: Text(action)),
          ]),
        )),
      );
}

class PendaftaranTokoPage extends StatefulWidget {
  final VoidCallback onSubmitted;
  const PendaftaranTokoPage({super.key, required this.onSubmitted});

  @override
  State<PendaftaranTokoPage> createState() => _PendaftaranTokoPageState();
}

class _PendaftaranTokoPageState extends State<PendaftaranTokoPage> {
  final _formKey = GlobalKey<FormState>();
  final _pemilik = TextEditingController();
  final _whatsapp = TextEditingController();
  final _namaToko = TextEditingController();
  final _nomorKios = TextEditingController();
  final _tahun = TextEditingController();
  final _jam = TextEditingController(text: '08.30 - 17.00 WIB');
  final Set<String> _selected = {};
  String? _documentPath;
  bool _accepted = false;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _pemilik.text = Injection.get<AuthViewModel>().currentUser.nama;
  }

  @override
  void dispose() {
    _pemilik.dispose(); _whatsapp.dispose(); _namaToko.dispose(); _nomorKios.dispose(); _tahun.dispose(); _jam.dispose();
    super.dispose();
  }

  Future<void> _pickDocument() async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 90);
    if (file == null || !mounted) return;
    final ext = file.name.split('.').last.toLowerCase();
    final size = await File(file.path).length();
    if (!mounted) return;
    if (!['jpg', 'jpeg', 'png'].contains(ext) || size > 5 * 1024 * 1024) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Pilih JPG, JPEG, atau PNG dengan ukuran maksimal 5 MB.')));
      return;
    }
    setState(() => _documentPath = file.path);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_documentPath == null) { _message('Unggah foto KTP atau Kartu NIB terlebih dahulu.'); return; }
    if (_selected.isEmpty) { _message('Pilih minimal satu kategori buku.'); return; }
    if (!_accepted) { _message('Setujui pernyataan data untuk melanjutkan.'); return; }
    setState(() => _loading = true);
    try {
      final repo = Injection.get<AuthViewModel>().getCurrentUserUseCase.repository;
      final doc = await repo.uploadStoreDocument(_documentPath!);
      final kiosId = _nomorKios.text.trim().toUpperCase().replaceAll(RegExp(r'\s+'), '');
      await repo.submitStoreApplication({
        'nama': _namaToko.text.trim(), 'pemilik': _pemilik.text.trim(),
        'whatsapp': _whatsapp.text.trim(), 'kios_id': kiosId,
        'tahun_berdiri': _tahun.text.trim().isEmpty ? null : int.parse(_tahun.text.trim()),
        'jam_operasional': _jam.text.trim(), 'spesialisasi': _selected.toList(),
        'dokumen_identitas_url': doc['dokumen_identitas_url'],
        'dokumen_identitas_file_key': doc['dokumen_identitas_file_key'],
        'menyetujui': true,
      });
      if (!mounted) return;
      widget.onSubmitted();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Pengajuan terkirim. Menunggu verifikasi Admin.')));
    } catch (error) {
      if (mounted) _message(error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _message(String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(title: Text('Pendaftaran Toko', style: sans(17, weight: FontWeight.w700)), backgroundColor: Colors.white, foregroundColor: AppColors.ink),
        body: Form(key: _formKey, child: ListView(padding: const EdgeInsets.all(16), children: [
          _notice(),
          const SizedBox(height: 12),
          _section('Informasi Pemilik Kios', Icons.badge_outlined, [
            _input('Nama Lengkap Pemilik', _pemilik, requiredField: true),
            _input('Nomor WhatsApp Aktif', _whatsapp, requiredField: true, keyboard: TextInputType.phone, hint: '+62 812-3456-7890'),
            Text('Foto KTP / Kartu NIB', style: sans(12, weight: FontWeight.w600)),
            const SizedBox(height: 6),
            _documentPicker(),
          ]),
          const SizedBox(height: 12),
          _section('Identitas Toko', Icons.storefront_outlined, [
            _input('Nama Kios / Toko Buku', _namaToko, requiredField: true),
            Row(children: [
              Expanded(child: _input('Nomor Blok/Stan', _nomorKios, requiredField: true, hint: 'A-05')),
              const SizedBox(width: 10),
              Expanded(child: _input('Tahun Berdiri', _tahun, keyboard: TextInputType.number, hint: 'Opsional')),
            ]),
            _input('Rencana Jam Buka', _jam, requiredField: true, hint: '08.30 - 17.00 WIB'),
          ]),
          const SizedBox(height: 12),
          _section('Koleksi & Spesialisasi', Icons.menu_book_outlined, [
            Text('Kategori buku yang dijual (pilih minimal 1)', style: sans(12, weight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(spacing: 7, runSpacing: 2, children: _spesialisasiToko.map((item) => FilterChip(
              label: Text(item), selected: _selected.contains(item),
              onSelected: (value) => setState(() => value ? _selected.add(item) : _selected.remove(item)),
            )).toList()),
          ]),
          const SizedBox(height: 12),
          CheckboxListTile(
            value: _accepted, onChanged: (v) => setState(() => _accepted = v ?? false),
            title: Text('Saya menyatakan data yang diisi benar dan memahami bahwa pengajuan akan diperiksa Admin Pasar Buku Wilis.', style: sans(11.5, height: 1.35)),
            controlAffinity: ListTileControlAffinity.leading, contentPadding: const EdgeInsets.symmetric(horizontal: 4),
            tileColor: const Color(0xFFF0F2FF), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          const SizedBox(height: 12),
          SizedBox(height: 50, child: FilledButton.icon(
            onPressed: _loading ? null : _submit,
            icon: _loading ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.send_outlined),
            label: Text(_loading ? 'Mengirim Pengajuan...' : 'Kirim Pengajuan Validasi'),
          )),
          const SizedBox(height: 8),
          TextButton(onPressed: () => Navigator.maybePop(context), child: const Text('Batal')),
          const SizedBox(height: 20),
        ])),
      );

  Widget _notice() => Container(
    padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: const Color(0xFFE6F1FF), borderRadius: BorderRadius.circular(15)),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Icon(Icons.verified_user_outlined, color: AppColors.primaryDark), const SizedBox(width: 10),
      Expanded(child: Text('Validasi Pengurus Pasar Wilis\nData kios Anda akan ditinjau sebelum Toko Saya dapat digunakan.', style: sans(12, height: 1.4))),
    ]),
  );

  Widget _section(String title, IconData icon, List<Widget> children) => Container(
    padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.slate200)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Icon(icon, color: AppColors.primary, size: 20), const SizedBox(width: 8), Text(title, style: sans(15, weight: FontWeight.w700))]),
      const SizedBox(height: 14),
      for (var i = 0; i < children.length; i++) ...[
        children[i],
        if (i < children.length - 1) const SizedBox(height: 12),
      ],
    ]),
  );

  Widget _input(String label, TextEditingController controller, {bool requiredField = false, TextInputType? keyboard, String? hint}) => Padding(
    padding: const EdgeInsets.only(bottom: 2),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: sans(12, weight: FontWeight.w600)), const SizedBox(height: 6),
      TextFormField(controller: controller, keyboardType: keyboard, decoration: InputDecoration(hintText: hint, filled: true, fillColor: const Color(0xFFF1F2FF), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none), contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12)),
        validator: (value) => requiredField && (value == null || value.trim().isEmpty) ? '$label wajib diisi.' : null),
    ]),
  );

  Widget _documentPicker() => InkWell(
        onTap: _pickDocument,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: double.infinity,
          height: _documentPath == null ? 110 : 210,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: const Color(0xFFF1F2FF),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: _documentPath == null
              ? Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Icon(Icons.add_photo_alternate_outlined, color: AppColors.primary, size: 28),
                  const SizedBox(height: 5),
                  Text('Ambil Foto atau Pilih File', style: sans(12, weight: FontWeight.w600)),
                  Text('Format JPG/JPEG/PNG, maksimal 5 MB', style: sans(11, color: AppColors.muted)),
                ])
              : Stack(fit: StackFit.expand, children: [
                  Image.file(
                    File(_documentPath!),
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const Center(child: Icon(Icons.broken_image_outlined, size: 36, color: AppColors.muted)),
                  ),
                  Positioned(
                    right: 8,
                    bottom: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(color: Colors.white.withAlpha(240), borderRadius: BorderRadius.circular(20)),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.edit_outlined, size: 15, color: AppColors.primary),
                        const SizedBox(width: 5),
                        Text('Ketuk untuk mengganti', style: sans(10, weight: FontWeight.w600, color: AppColors.primaryDark)),
                      ]),
                    ),
                  ),
                ]),
        ),
      );
}
