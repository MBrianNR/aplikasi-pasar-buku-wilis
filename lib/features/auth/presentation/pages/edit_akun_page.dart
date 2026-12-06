import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/foto_lokal.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../viewmodels/auth_viewmodel.dart';

class EditAkunPage extends StatefulWidget {
  final AuthViewModel authVm;
  const EditAkunPage({super.key, required this.authVm});

  @override
  State<EditAkunPage> createState() => _EditAkunPageState();
}

class _EditAkunPageState extends State<EditAkunPage> {
  late final TextEditingController _nama;
  late final TextEditingController _email;
  late String _jenisKelamin;
  late String _tanggalLahir;
  late String _nomorTelepon;
  late String _kataSandi;
  late String? _fotoPath;
  bool _fotoBerubah = false;
  bool _sedangMenyimpan = false;
  late Set<String> _kategoriFavorit;

  static const _kategori = [
    'Novel & Sastra',
    'Buku Pelajaran',
    'Kuliah & Teknik',
    'Kamus & Bahasa',
    'Komik & Manga',
    'Agama & Filsafat',
    'Majalah Antik',
  ];

  @override
  void initState() {
    super.initState();
    final vm = widget.authVm;
    _nama = TextEditingController(text: vm.currentUser.nama);
    _email = TextEditingController(text: vm.currentUser.email);
    _jenisKelamin = vm.jenisKelamin;
    _tanggalLahir = vm.tanggalLahir;
    _nomorTelepon = vm.nomorTelepon;
    _kataSandi = vm.kataSandi;
    _fotoPath = vm.fotoProfilPath;
    _kategoriFavorit = Set.of(vm.kategoriFavorit);
  }

  @override
  void dispose() {
    _nama.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _pilihFoto() async {
    final foto = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (foto != null && mounted) {
      setState(() {
        _fotoPath = foto.path;
        _fotoBerubah = true;
      });
    }
  }

  Future<void> _ubahTeks({required String judul, required String nilai, required ValueChanged<String> onSimpan, bool sandi = false}) async {
    final hasil = await showWilisDialog<String>(
      context: context,
      builder: (_) => _DialogUbahTeks(judul: judul, nilai: nilai, sandi: sandi),
    );
    if (hasil != null && hasil.isNotEmpty && mounted) onSimpan(hasil);
  }

  Future<void> _pilihJenisKelamin() async {
    final hasil = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          for (final pilihan in ['Laki-laki', 'Perempuan', 'Tidak ingin menyebutkan'])
            ListTile(title: Text(pilihan), onTap: () => Navigator.pop(context, pilihan)),
        ]),
      ),
    );
    if (hasil != null && mounted) setState(() => _jenisKelamin = hasil);
  }

  Future<void> _pilihTanggalLahir() async {
    final hasil = await showDatePicker(
      context: context,
      initialDate: DateTime(2000),
      firstDate: DateTime(1920),
      lastDate: DateTime.now(),
    );
    if (hasil != null && mounted) {
      setState(() => _tanggalLahir = '${hasil.day.toString().padLeft(2, '0')}/${hasil.month.toString().padLeft(2, '0')}/${hasil.year}');
    }
  }

  Future<void> _pilihKategori() async {
    final pilihan = Set<String>.of(_kategoriFavorit);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Kategori Favorit', style: sans(18, weight: FontWeight.w700)),
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 6, children: [
                for (final item in _kategori)
                  FilterChip(
                    label: Text(item),
                    selected: pilihan.contains(item),
                    onSelected: (selected) => setSheetState(() {
                      if (selected) {
                        pilihan.add(item);
                      } else {
                        pilihan.remove(item);
                      }
                    }),
                  ),
              ]),
              const SizedBox(height: 12),
              SizedBox(width: double.infinity, child: FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Simpan'))),
            ]),
          ),
        ),
      ),
    );
    if (mounted) setState(() => _kategoriFavorit = pilihan);
  }

  Future<void> _simpan() async {
    if (_sedangMenyimpan) return;
    if (_nama.text.trim().isEmpty || _email.text.trim().isEmpty) {
      pesan(context, 'Nama lengkap dan email wajib diisi.');
      return;
    }
    setState(() => _sedangMenyimpan = true);
    if (_fotoBerubah && _fotoPath != null) {
      try {
        await widget.authVm.uploadProfilePhoto(_fotoPath!);
      } catch (error) {
        if (mounted) {
          setState(() => _sedangMenyimpan = false);
          pesan(context, error.toString());
        }
        return;
      }
    }
    if (!mounted) return;
    widget.authVm.updateProfile(
      nama: _nama.text,
      email: _email.text,
      jenisKelamin: _jenisKelamin,
      tanggalLahir: _tanggalLahir,
      nomorTelepon: _nomorTelepon,
      kataSandi: _kataSandi,
      fotoProfilPath: _fotoPath,
      kategoriFavorit: _kategoriFavorit,
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          title: Text('Akun', style: sans(18, weight: FontWeight.w700)),
          actions: [TextButton(onPressed: _sedangMenyimpan ? null : _simpan, child: Text(_sedangMenyimpan ? 'Mengunggah…' : 'Simpan', style: sans(13, weight: FontWeight.w700, color: AppColors.primaryDark)))],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(22, 24, 22, 32),
          children: [
            Center(
              child: Column(children: [
                Stack(alignment: Alignment.bottomRight, children: [
                  ClipOval(
                    child: _fotoPath != null && _fotoBerubah
                        ? fotoLokal(_fotoPath!, width: 142, height: 142, fit: BoxFit.cover)
                        : widget.authVm.currentUser.fotoProfilUrl != null
                            ? Image.network(widget.authVm.currentUser.fotoProfilUrl!, width: 142, height: 142, fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Image.asset('assets/images/avatar_default.jpg', width: 142, height: 142, fit: BoxFit.cover))
                            : _fotoPath != null
                                ? fotoLokal(_fotoPath!, width: 142, height: 142, fit: BoxFit.cover)
                                : Image.asset('assets/images/avatar_default.jpg', width: 142, height: 142, fit: BoxFit.cover),
                  ),
                  Material(
                    color: AppColors.primaryDark,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: _pilihFoto,
                      child: const Padding(
                        padding: EdgeInsets.all(8),
                        child: Icon(Icons.edit, size: 17, color: Colors.white),
                      ),
                    ),
                  ),
                ]),
                const SizedBox(height: 18),
                Text('Format JPG/JPEG/PNG maks 5MB', style: sans(11, color: AppColors.muted)),
              ]),
            ),
            const SizedBox(height: 42),
            Text('Pengaturan Profil', style: sans(18, weight: FontWeight.w800)),
            const SizedBox(height: 14),
            _barisProfil('Nama Lengkap', _nama.text, onTap: () => _ubahTeks(judul: 'Nama Lengkap', nilai: _nama.text, onSimpan: (v) => setState(() => _nama.text = v)), ikon: Icons.edit),
            _barisProfil('Email', _email.text, onTap: () => _ubahTeks(judul: 'Email', nilai: _email.text, onSimpan: (v) => setState(() => _email.text = v))),
            _barisProfil('Kata Sandi', 'Atur Kata Sandi', onTap: () => _ubahTeks(judul: 'Kata Sandi Baru', nilai: '', sandi: true, onSimpan: (v) => setState(() => _kataSandi = v)), tautan: true),
            _barisProfil('Jenis Kelamin', _jenisKelamin, onTap: _pilihJenisKelamin, tautan: true),
            _barisProfil('Tanggal Lahir', _tanggalLahir, onTap: _pilihTanggalLahir, tautan: true),
            _barisProfil('No. Telepon', _nomorTelepon, onTap: () => _ubahTeks(judul: 'Nomor Telepon', nilai: _nomorTelepon.startsWith('Masukkan') ? '' : _nomorTelepon, onSimpan: (v) => setState(() => _nomorTelepon = v)), tautan: true),
            const Padding(padding: EdgeInsets.symmetric(vertical: 14), child: Divider()),
            Row(children: [
              Expanded(child: Text('Kategori Favorit', style: sans(18, weight: FontWeight.w800))),
              IconButton(onPressed: _pilihKategori, icon: const Icon(Icons.edit, size: 20, color: AppColors.ink)),
            ]),
            Text('Pilih kategori buku yang kamu sukai untuk mendapatkan rekomendasi yang serupa.', style: sans(12, color: AppColors.muted, height: 1.45)),
            if (_kategoriFavorit.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(spacing: 7, runSpacing: 7, children: [for (final item in _kategoriFavorit) Chip(label: Text(item))]),
            ],
          ],
        ),
      );

  Widget _barisProfil(String label, String value, {required VoidCallback onTap, bool tautan = false, IconData? ikon}) =>
      InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(label, style: sans(11, color: AppColors.muted)),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: sans(14, weight: FontWeight.w700, color: AppColors.ink).copyWith(
                    decoration: tautan ? TextDecoration.underline : TextDecoration.none,
                  ),
                ),
              ]),
            ),
            if (ikon != null) Icon(ikon, size: 18, color: AppColors.ink),
          ]),
        ),
      );
}

/// Dialog owns its text controller so it stays alive until its route is removed.
class _DialogUbahTeks extends StatefulWidget {
  const _DialogUbahTeks({required this.judul, required this.nilai, required this.sandi});

  final String judul;
  final String nilai;
  final bool sandi;

  @override
  State<_DialogUbahTeks> createState() => _DialogUbahTeksState();
}

class _DialogUbahTeksState extends State<_DialogUbahTeks> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.nilai);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.judul, style: sans(17, weight: FontWeight.w700)),
        content: TextField(
          controller: _controller,
          obscureText: widget.sandi,
          autofocus: true,
          decoration: InputDecoration(hintText: widget.judul),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(context, _controller.text.trim()), child: const Text('Simpan')),
        ],
      );
}
