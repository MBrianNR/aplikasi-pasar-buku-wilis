import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/foto_lokal.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/utils/api_exception.dart';
import '../../../auth/data/datasources/auth_remote_datasource.dart';
import '../../domain/entities/buku.dart';
import '../../domain/usecases/create_buku_usecase.dart';
import '../../domain/usecases/update_buku_usecase.dart';

class TambahBukuPage extends StatefulWidget {
  final String kiosId;
  final Buku? buku;
  const TambahBukuPage({super.key, required this.kiosId, this.buku});

  @override
  State<TambahBukuPage> createState() => _TambahBukuPageState();
}

class _TambahBukuPageState extends State<TambahBukuPage> {
  final _formKey = GlobalKey<FormState>();
  final _judul = TextEditingController();
  final _penulis = TextEditingController();
  final _penerbit = TextEditingController();
  final _tahun = TextEditingController();
  final _kondisi = TextEditingController();
  final _halaman = TextEditingController();
  final _deskripsi = TextEditingController();
  final _harga = TextEditingController();
  final _foto = <String>[];
  String? _kategori;
  int _stok = 1;
  bool _mengirim = false;
  String _statusPengiriman = 'Menerbitkan...';
  bool get _modeEdit => widget.buku != null;

  static const _kategoriBuku = [
    'Buku Pelajaran',
    'Novel & Sastra',
    'Buku Kuliah & Referensi Akademik',
    'Kamus & Bahasa',
    'Komik',
    'Agama & Kitab',
    'Majalah',
    'Buku Langka & Antik',
  ];

  @override
  void initState() {
    super.initState();
    final buku = widget.buku;
    if (buku == null) return;
    _judul.text = buku.judul;
    _penulis.text = buku.penulis;
    _penerbit.text = buku.penerbit ?? '';
    _tahun.text = buku.tahunTerbit ?? '';
    _kondisi.text = buku.kondisiFisik ?? '';
    _halaman.text = buku.jumlahHalaman?.toString() ?? '';
    _deskripsi.text = buku.deskripsi ?? '';
    _harga.text = buku.harga.toString();
    _kategori = _kategoriBuku.contains(buku.kategori) ? buku.kategori : null;
    _stok = buku.jumlah;
    _foto.addAll([
      if (buku.coverUrl != null && buku.coverUrl!.isNotEmpty) buku.coverUrl!,
      ...buku.fotoTambahanUrls.where((url) => url.isNotEmpty),
    ]);
  }

  @override
  void dispose() {
    _judul.dispose();
    _penulis.dispose();
    _penerbit.dispose();
    _tahun.dispose();
    _kondisi.dispose();
    _halaman.dispose();
    _deskripsi.dispose();
    _harga.dispose();
    super.dispose();
  }

  Future<void> _tambahFoto() async {
    if (_foto.length >= 5) {
      pesan(context, 'Maksimal 5 foto untuk satu buku.');
      return;
    }
    final hasil = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
      maxWidth: 1600,
    );
    if (hasil != null && mounted) setState(() => _foto.add(hasil.path));
  }

  Future<void> _terbitkan() async {
    if (_mengirim) return;
    if (!_formKey.currentState!.validate()) return;
    if (_kategori == null) {
      pesan(context, 'Pilih kategori buku terlebih dahulu.');
      return;
    }
    final harga = int.tryParse(_harga.text.trim());
    if (harga == null) {
      pesan(context, 'Masukkan harga dalam angka.');
      return;
    }
    setState(() => _mengirim = true);
    try {
      final urls = <String>[];
      final auth = Injection.get<AuthRemoteDataSource>();
      for (var index = 0; index < _foto.length; index++) {
        if (!mounted) return;
        final foto = _foto[index];
        if (foto.startsWith('https://')) {
          urls.add(foto);
        } else {
          setState(() => _statusPengiriman = 'Mengunggah foto ${index + 1}/${_foto.length}...');
          urls.add(await auth.uploadBookPhoto(foto));
        }
      }
      if (mounted) setState(() => _statusPengiriman = _modeEdit ? 'Menyimpan perubahan...' : 'Menerbitkan...');
      final data = Buku(
        id: widget.buku?.id,
        tanggal: widget.buku?.tanggal ?? DateTime.now().toIso8601String(),
        judul: _judul.text.trim(),
        kategori: _kategori!,
        penulis: _penulis.text.trim(),
        jumlah: _stok,
        pemasok: '',
        harga: harga,
        coverUrl: urls.isEmpty ? null : urls.first,
        fotoTambahanUrls: urls.length < 2 ? const [] : urls.skip(1).toList(),
        deskripsi: _deskripsi.text.trim().isEmpty ? null : _deskripsi.text.trim(),
        penerbit: _penerbit.text.trim().isEmpty ? null : _penerbit.text.trim(),
        tahunTerbit: _tahun.text.trim().isEmpty ? null : _tahun.text.trim(),
        kondisiFisik: _kondisi.text.trim().isEmpty ? null : _kondisi.text.trim(),
        jumlahHalaman: _halaman.text.trim().isEmpty ? null : int.tryParse(_halaman.text.trim()),
        kiosId: widget.kiosId,
      );
      if (_modeEdit) {
        await Injection.get<UpdateBukuUseCase>().execute(data);
      } else {
        await Injection.get<CreateBukuUseCase>().execute(data);
      }
      if (!mounted) return;
      pesan(context, _modeEdit ? 'Perubahan buku berhasil disimpan.' : 'Buku berhasil diterbitkan ke katalog.');
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      final message = error is ApiException ? error.message : 'Buku gagal diterbitkan. Coba lagi.';
      pesan(context, message);
    } finally {
      if (mounted) setState(() => _mengirim = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          title: Text(_modeEdit ? 'Edit Buku' : 'Tambah Buku', style: sans(17, weight: FontWeight.w700)),
          actions: [
            IconButton(onPressed: () => pesan(context, 'Draf buku belum tersedia.'), icon: const Icon(Icons.bookmark_border)),
            IconButton(onPressed: () => pesan(context, 'Bagikan buku tersedia setelah diterbitkan.'), icon: const Icon(Icons.share_outlined)),
          ],
        ),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              _kartuFoto(),
              const SizedBox(height: 12),
              _kartuInformasi(),
              const SizedBox(height: 12),
              _kartuDeskripsi(),
              const SizedBox(height: 12),
              _kartuHargaStok(),
              const SizedBox(height: 16),
              SizedBox(
                height: 48,
                child: FilledButton.icon(
                  onPressed: _mengirim ? null : _terbitkan,
                  icon: _mengirim
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.publish),
                  label: Text(
                    _mengirim ? _statusPengiriman : _modeEdit ? 'Simpan Perubahan' : 'Terbitkan Buku ke Katalog',
                    style: sans(14, weight: FontWeight.w700, color: Colors.white),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primaryDark,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Dengan menerbitkan, Anda menyetujui ketersediaan buku dapat diverifikasi oleh pengelola Pasar Wilis.',
                textAlign: TextAlign.center,
                style: sans(10.5, color: AppColors.body, height: 1.35),
              ),
            ],
          ),
        ),
      );

  Widget _kartuFoto() => _card(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.photo_library_outlined, size: 18, color: AppColors.primaryDark),
            const SizedBox(width: 8),
            Expanded(child: Text('Foto Sampul & Fisik Buku', style: sans(14, weight: FontWeight.w700))),
            const Pill('Maks 5 Foto', background: AppColors.sky100, foreground: AppColors.primaryDark, fontSize: 9, letterSpacing: 0),
          ]),
          const SizedBox(height: 12),
          Text(
            'Unggah foto jelas kondisi fisik buku, sampul depan, punggung jilidan, dan halaman info terbitan/ISBN.',
            style: sans(11, color: AppColors.body, height: 1.4),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 112,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _foto.length + (_foto.length < 5 ? 1 : 0),
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) => index < _foto.length ? _fotoItem(index) : _tombolTambahFoto(),
            ),
          ),
        ]),
      );

  Widget _fotoItem(int index) => SizedBox(
        width: 96,
        child: Stack(fit: StackFit.expand, children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: _foto[index].startsWith('https://')
                ? Image.network(_foto[index], fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.broken_image_outlined))
                : fotoLokal(_foto[index], fit: BoxFit.cover),
          ),
          Positioned(
            left: 6,
            bottom: 6,
            child: Pill(
              index == 0 ? 'Utama' : index == 1 ? 'Punggung' : 'Foto ${index + 1}',
              background: index == 0 ? AppColors.primaryDark : Colors.black54,
              foreground: Colors.white,
              fontSize: 9,
              letterSpacing: 0,
            ),
          ),
          Positioned(
            top: 4,
            right: 4,
            child: GestureDetector(
              onTap: () => setState(() => _foto.removeAt(index)),
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                child: const Icon(Icons.close, size: 14, color: AppColors.ink),
              ),
            ),
          ),
        ]),
      );

  Widget _tombolTambahFoto() => InkWell(
        onTap: _tambahFoto,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 96,
          decoration: BoxDecoration(color: const Color(0xFFF0F2FF), borderRadius: BorderRadius.circular(12)),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Icon(Icons.add_a_photo_outlined, color: AppColors.primaryDark),
            const SizedBox(height: 4),
            Text('+ Foto', style: sans(11, weight: FontWeight.w700, color: AppColors.primaryDark)),
            Text('Depan/Isi', style: sans(10, color: AppColors.muted)),
          ]),
        ),
      );

  Widget _kartuInformasi() => _card(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _judulBagian(Icons.menu_book_outlined, 'Informasi Dasar Buku'),
          const SizedBox(height: 12),
          _input('Judul Buku & Subjudul', _judul, wajib: true, contoh: 'Cth: Bumi Manusia (Tetralogi Buru Vol. 1)'),
          const SizedBox(height: 9),
          _input('Penulis / Pengarang', _penulis, wajib: true, contoh: 'Cth: Pramoedya Ananta Toer'),
          const SizedBox(height: 9),
          Row(children: [
            Expanded(child: _input('Penerbit', _penerbit, contoh: 'Cth: Hasta Mitra')),
            const SizedBox(width: 9),
            Expanded(child: _input('Tahun Terbit', _tahun, contoh: 'Cth: 1980', keyboard: TextInputType.number)),
          ]),
          const SizedBox(height: 9),
          Text('Kategori / Genre Wilis *', style: sans(11, weight: FontWeight.w600)),
          const SizedBox(height: 5),
          DropdownButtonFormField<String>(
            initialValue: _kategori,
            decoration: _decoration('Pilih Kategori Khusus Wilis'),
            items: [for (final item in _kategoriBuku) DropdownMenuItem(value: item, child: Text(item, style: sans(12)))],
            onChanged: (value) => setState(() => _kategori = value),
            validator: (value) => value == null ? 'Kategori wajib dipilih' : null,
          ),
          const SizedBox(height: 9),
          Row(children: [
            Expanded(child: _input('Kondisi Fisik', _kondisi, contoh: 'Cth: Bekas Baik / Koleksi')),
            const SizedBox(width: 9),
            Expanded(child: _input('Jumlah Halaman', _halaman, contoh: 'Cth: 535 hlm', keyboard: TextInputType.number)),
          ]),
        ]),
      );

  Widget _kartuDeskripsi() => _card(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _judulBagian(Icons.article_outlined, 'Deskripsi Buku'),
          const SizedBox(height: 10),
          TextFormField(
            controller: _deskripsi,
            minLines: 3,
            maxLines: 5,
            style: sans(12, color: AppColors.ink),
            decoration: _decoration('Ceritakan kondisi dan keunikan buku'),
          ),
        ]),
      );

  Widget _kartuHargaStok() => _card(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _judulBagian(Icons.payments_outlined, 'Harga & Ketersediaan'),
          const SizedBox(height: 12),
          _input('Harga Jual Buku', _harga, wajib: true, contoh: '85.000', keyboard: TextInputType.number, prefix: 'Rp'),
          const SizedBox(height: 18),
          Row(children: [
            Expanded(child: Text('Jumlah Stok Buku', style: sans(11, weight: FontWeight.w600))),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(color: const Color(0xFFF0F2FF), borderRadius: BorderRadius.circular(12)),
              child: Row(children: [
                _tombolStok(Icons.remove, _stok > 0 ? () => setState(() => _stok--) : null),
                SizedBox(width: 42, child: Text('$_stok', textAlign: TextAlign.center, style: sans(13, weight: FontWeight.w700, color: AppColors.primaryDark))),
                _tombolStok(Icons.add, () => setState(() => _stok++)),
              ]),
            ),
          ]),
        ]),
      );

  Widget _tombolStok(IconData ikon, VoidCallback? aksi) => SizedBox(
        width: 32,
        height: 32,
        child: IconButton.filledTonal(
          onPressed: aksi,
          icon: Icon(ikon, size: 18),
          style: IconButton.styleFrom(backgroundColor: Colors.white, foregroundColor: AppColors.primaryDark, padding: EdgeInsets.zero),
        ),
      );

  Widget _judulBagian(IconData ikon, String judul) => Row(children: [
        Icon(ikon, size: 18, color: AppColors.primaryDark),
        const SizedBox(width: 8),
        Text(judul, style: sans(14, weight: FontWeight.w700)),
      ]);

  Widget _input(
    String label,
    TextEditingController controller, {
    bool wajib = false,
    String? contoh,
    TextInputType? keyboard,
    String? prefix,
  }) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('$label${wajib ? ' *' : ''}', style: sans(11, weight: FontWeight.w600)),
        const SizedBox(height: 5),
        TextFormField(
          controller: controller,
          keyboardType: keyboard,
          inputFormatters: keyboard == TextInputType.number ? [FilteringTextInputFormatter.digitsOnly] : null,
          style: sans(12, color: AppColors.ink),
          decoration: _decoration(contoh ?? label, prefix: prefix),
          validator: wajib ? (value) => value == null || value.trim().isEmpty ? '$label wajib diisi' : null : null,
        ),
      ]);

  InputDecoration _decoration(String hint, {String? prefix}) => InputDecoration(
        hintText: hint,
        hintStyle: sans(12, color: AppColors.muted),
        filled: true,
        fillColor: const Color(0xFFF1F2FF),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        prefixText: prefix == null ? null : '$prefix  ',
        prefixStyle: sans(13, weight: FontWeight.w700, color: AppColors.primaryDark),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(9), borderSide: const BorderSide(color: AppColors.border)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(9), borderSide: const BorderSide(color: AppColors.border)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(9), borderSide: const BorderSide(color: AppColors.primary, width: 1.3)),
        errorStyle: sans(10, color: Colors.red),
      );

  Widget _card({required Widget child}) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.slate200),
        ),
        child: child,
      );
}
