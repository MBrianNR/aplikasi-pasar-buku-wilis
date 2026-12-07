import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/foto_lokal.dart';
import '../../../../core/widgets/common_widgets.dart';

class ProfilTokoData {
  final String nama;
  final String pemilik;
  final String kios;
  final String tahun;
  final String whatsapp;
  final String status;
  final String jam;
  final List<String> spesialisasi;
  final String? fotoPath;
  final String? fotoUrl;

  const ProfilTokoData({
    required this.nama,
    required this.pemilik,
    required this.kios,
    required this.tahun,
    required this.whatsapp,
    required this.status,
    required this.jam,
    required this.spesialisasi,
    this.fotoPath,
    this.fotoUrl,
  });
}

class EditProfilTokoPage extends StatefulWidget {
  final ProfilTokoData profil;
  const EditProfilTokoPage({super.key, required this.profil});

  @override
  State<EditProfilTokoPage> createState() => _EditProfilTokoPageState();
}

class _EditProfilTokoPageState extends State<EditProfilTokoPage> {
  static const _kategoriToko = <String>[
    'Buku Pelajaran',
    'Novel & Sastra',
    'Buku Kuliah & Referensi Akademik',
    'Kamus & Bahasa',
    'Komik',
    'Agama & Kitab',
    'Majalah',
    'Buku Langka & Antik',
  ];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nama;
  late final TextEditingController _pemilik;
  late final TextEditingController _kios;
  late final TextEditingController _tahun;
  late final TextEditingController _whatsapp;
  late final TextEditingController _jam;
  late String _status;
  late Set<String> _spesialisasi;
  String? _fotoPath;

  @override
  void initState() {
    super.initState();
    final profil = widget.profil;
    _nama = TextEditingController(text: profil.nama);
    _pemilik = TextEditingController(text: profil.pemilik);
    _kios = TextEditingController(text: profil.kios);
    _tahun = TextEditingController(text: profil.tahun);
    _whatsapp = TextEditingController(text: profil.whatsapp);
    _jam = TextEditingController(text: profil.jam);
    _status = profil.status;
    _spesialisasi = profil.spesialisasi
        .where(_kategoriToko.contains)
        .toSet();
    _fotoPath = profil.fotoPath;
  }

  @override
  void dispose() {
    _nama.dispose();
    _pemilik.dispose();
    _kios.dispose();
    _tahun.dispose();
    _whatsapp.dispose();
    _jam.dispose();
    super.dispose();
  }

  Future<void> _pilihFoto() async {
    final foto = await ImagePicker()
        .pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (foto != null && mounted) setState(() => _fotoPath = foto.path);
  }

  void _simpan() {
    if (!_formKey.currentState!.validate()) return;
    if (_spesialisasi.isEmpty) {
      pesan(context, 'Pilih minimal satu kategori buku.');
      return;
    }
    Navigator.pop(
      context,
      ProfilTokoData(
        nama: _nama.text.trim(),
        pemilik: _pemilik.text.trim(),
        kios: _kios.text.trim(),
        tahun: _tahun.text.trim(),
        whatsapp: _whatsapp.text.trim(),
        status: _status,
        jam: _jam.text.trim(),
        spesialisasi: _kategoriToko
            .where(_spesialisasi.contains)
            .toList(growable: false),
        fotoPath: _fotoPath,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          title: Text('Edit Profil Toko',
              style: sans(17, weight: FontWeight.w700)),
        ),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
            children: [
              _info(),
              const SizedBox(height: 12),
              _kartuProfil(),
              const SizedBox(height: 12),
              _kartuInformasiKios(),
              const SizedBox(height: 12),
              _kartuKontak(),
            ],
          ),
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            decoration: const BoxDecoration(color: Colors.white, boxShadow: [
              BoxShadow(
                  color: Color(0x140F172A),
                  blurRadius: 12,
                  offset: Offset(0, -3))
            ]),
            child: Row(children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.maybePop(context),
                  style: OutlinedButton.styleFrom(
                      backgroundColor: const Color(0xFFEEF0FF),
                      side: BorderSide.none,
                      padding: const EdgeInsets.symmetric(vertical: 14)),
                  child: Text('Batal',
                      style: sans(14,
                          weight: FontWeight.w600, color: AppColors.body)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  onPressed: _simpan,
                  icon: const Icon(Icons.check),
                  label: Text('Simpan Perubahan',
                      style: sans(14,
                          weight: FontWeight.w700, color: Colors.white)),
                  style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primaryDark,
                      padding: const EdgeInsets.symmetric(vertical: 14)),
                ),
              ),
            ]),
          ),
        ),
      );

  Widget _info() => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: const Color(0xFFDFEDFF),
            borderRadius: BorderRadius.circular(14)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.info, size: 18, color: AppColors.primaryDark),
          const SizedBox(width: 8),
          Expanded(
              child: Text(
                  'Status toko yang disimpan akan ditampilkan pada denah pasar.',
                  style: sans(12, color: AppColors.body, height: 1.4))),
        ]),
      );

  Widget _kartuProfil() => Container(
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: _dekorasiKartu(),
        child: Column(children: [
          Stack(alignment: Alignment.bottomRight, children: [
            CircleAvatar(
              radius: 37,
              backgroundColor: AppColors.sky100,
              child: ClipOval(
                child: SizedBox(
                  width: 74,
                  height: 74,
                  child: _fotoPath != null
                      ? fotoLokal(_fotoPath!,
                          width: 74, height: 74, fit: BoxFit.cover)
                      : widget.profil.fotoUrl != null &&
                              widget.profil.fotoUrl!.isNotEmpty
                          ? Image.network(
                              widget.profil.fotoUrl!,
                              width: 74,
                              height: 74,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const Icon(
                                Icons.store_outlined,
                                size: 34,
                                color: AppColors.primaryDark,
                              ),
                            )
                          : const Icon(
                              Icons.store_outlined,
                              size: 34,
                              color: AppColors.primaryDark,
                            ),
                ),
              ),
            ),
            InkWell(
              onTap: _pilihFoto,
              child: Container(
                padding: const EdgeInsets.all(7),
                decoration: const BoxDecoration(
                    color: AppColors.primaryDark, shape: BoxShape.circle),
                child: const Icon(Icons.edit, size: 16, color: Colors.white),
              ),
            ),
          ]),
          const SizedBox(height: 10),
          Text(_nama.text.isEmpty ? 'Nama Toko' : _nama.text,
              style: sans(16, weight: FontWeight.w700)),
          const SizedBox(height: 3),
          Text('${_kios.text} • ${_pemilik.text}',
              style: sans(12, color: AppColors.muted)),
          const SizedBox(height: 10),
          const Pill('Format JPG/JPEG/PNG maks. 5MB',
              background: Color(0xFFEEF0FF),
              foreground: AppColors.body,
              fontSize: 10,
              weight: FontWeight.w500,
              letterSpacing: 0),
        ]),
      );

  Widget _kartuInformasiKios() => Container(
        padding: const EdgeInsets.all(14),
        decoration: _dekorasiKartu(),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _judulBagian(Icons.storefront_outlined, 'Informasi Utama Kios'),
          const SizedBox(height: 16),
          _field('Nama Toko / Kios', _nama, wajib: true, berubah: true),
          const SizedBox(height: 12),
          _field('Nama Pemilik / Penanggung Jawab', _pemilik,
              wajib: true, berubah: true),
          const SizedBox(height: 12),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
                child: _field('Nomor Kios (ditetapkan admin)', _kios,
                    wajib: true, readOnly: true)),
            const SizedBox(width: 10),
            Expanded(
                child: _field('Tahun Berdiri (opsional)', _tahun,
                    keyboard: TextInputType.number)),
          ]),
        ]),
      );

  Widget _kartuKontak() => Container(
        padding: const EdgeInsets.all(14),
        decoration: _dekorasiKartu(),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _judulBagian(Icons.access_time, 'Kontak & Jam Operasional'),
          const SizedBox(height: 16),
          _field('Nomor WhatsApp Toko', _whatsapp,
              wajib: true, keyboard: TextInputType.phone),
          const SizedBox(height: 14),
          Text('Status Kios Pengunjung',
              style: sans(11, weight: FontWeight.w600, color: AppColors.body)),
          const SizedBox(height: 6),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(
                  value: 'Buka',
                  label: Text('Buka'),
                  icon: Icon(Icons.circle, size: 8)),
              ButtonSegment(
                  value: 'Tutup Sementara',
                  label: Text('Tutup Sementara'),
                  icon: Icon(Icons.circle, size: 8)),
              ButtonSegment(
                  value: 'Tutup',
                  label: Text('Tutup'),
                  icon: Icon(Icons.circle, size: 8)),
            ],
            selected: {_status},
            onSelectionChanged: (pilihan) =>
                setState(() => _status = pilihan.first),
            showSelectedIcon: false,
            style: ButtonStyle(
                textStyle:
                    WidgetStatePropertyAll(sans(10, weight: FontWeight.w600))),
          ),
          const SizedBox(height: 14),
          _field('Jam Buka', _jam, wajib: true),
          const SizedBox(height: 18),
          _judulBagian(Icons.menu_book_outlined, 'Koleksi & Kategori'),
          const SizedBox(height: 8),
          Text('Kategori buku yang dijual (pilih minimal 1)',
              style: sans(11, weight: FontWeight.w600, color: AppColors.body)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 7,
            runSpacing: 2,
            children: _kategoriToko.map((kategori) => FilterChip(
              label: Text(kategori),
              selected: _spesialisasi.contains(kategori),
              onSelected: (selected) => setState(() {
                if (selected) {
                  _spesialisasi.add(kategori);
                } else {
                  _spesialisasi.remove(kategori);
                }
              }),
            )).toList(),
          ),
        ]),
      );

  BoxDecoration _dekorasiKartu() => BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(17),
      border: Border.all(color: AppColors.slate200));

  Widget _judulBagian(IconData ikon, String judul) => Row(children: [
        Icon(ikon, size: 19, color: AppColors.primaryDark),
        const SizedBox(width: 8),
        Text(judul, style: sans(15, weight: FontWeight.w700)),
      ]);

  Widget _field(String label, TextEditingController controller,
          {bool wajib = false,
          bool berubah = false,
          bool readOnly = false,
          TextInputType? keyboard}) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(TextSpan(
              style: sans(11, weight: FontWeight.w600, color: AppColors.body),
              children: [
                TextSpan(text: label),
                if (wajib)
                  const TextSpan(
                      text: ' *', style: TextStyle(color: Colors.red)),
              ])),
          const SizedBox(height: 5),
          TextFormField(
            controller: controller,
            keyboardType: keyboard,
            readOnly: readOnly,
            onChanged: berubah ? (_) => setState(() {}) : null,
            validator: wajib
                ? (value) => (value == null || value.trim().isEmpty)
                    ? '$label wajib diisi'
                    : null
                : null,
            style: sans(13, color: AppColors.ink),
            decoration: InputDecoration(
              filled: true,
              fillColor: const Color(0xFFF0F1FF),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(13),
                  borderSide: BorderSide.none),
              enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(13),
                  borderSide: BorderSide.none),
              focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(13),
                  borderSide:
                      const BorderSide(color: AppColors.primary, width: 1.2)),
            ),
          ),
        ],
      );
}
