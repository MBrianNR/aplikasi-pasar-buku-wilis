import 'package:flutter/material.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../auth/data/datasources/auth_remote_datasource.dart';
import '../../../auth/presentation/pages/login_page.dart';
import '../../data/datasources/chat_remote_datasource.dart';

class AsistenRekomendasiPage extends StatefulWidget {
  const AsistenRekomendasiPage({super.key});

  static Future<void> buka(BuildContext context) async {
    final auth = Injection.get<AuthRemoteDataSource>();
    if (auth.currentUser == null) {
      final berhasilMasuk = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
            builder: (_) => const LoginPage(returnToCaller: true)),
      );
      if (!context.mounted ||
          berhasilMasuk != true ||
          auth.currentUser == null) {
        return;
      }
    }
    if (!context.mounted) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => const AsistenRekomendasiPage()),
    );
  }

  @override
  State<AsistenRekomendasiPage> createState() => _AsistenRekomendasiPageState();
}

class _AsistenRekomendasiPageState extends State<AsistenRekomendasiPage> {
  final _api = Injection.get<ChatRemoteDataSource>();
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final List<Map<String, String>> _pesan = [
    {
      'role': 'model',
      'content':
          'Halo! Saya bisa membantu mencari buku dari katalog Pasar Buku Wilis. Ceritakan buku atau topik yang kamu cari, termasuk kisaran harga jika ada.'
    }
  ];
  final List<Map<String, String>> _riwayat = [];
  bool _mengirim = false;

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _gulungKeBawah() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _kirim([String? saran]) async {
    final pertanyaan = (saran ?? _input.text).trim();
    if (pertanyaan.isEmpty || _mengirim) return;
    _input.clear();
    final riwayatSebelumnya =
        _riwayat.map((item) => Map<String, String>.from(item)).toList();
    setState(() {
      _mengirim = true;
      _pesan.add({'role': 'user', 'content': pertanyaan});
    });
    _gulungKeBawah();
    try {
      final jawaban = await _api.rekomendasiBuku(
          pesan: pertanyaan, riwayat: riwayatSebelumnya);
      if (!mounted) return;
      setState(() {
        _pesan.add({'role': 'model', 'content': jawaban});
        _riwayat.addAll([
          {'role': 'user', 'content': pertanyaan},
          {'role': 'model', 'content': jawaban},
        ]);
        if (_riwayat.length > 10) _riwayat.removeRange(0, _riwayat.length - 10);
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _pesan.add({
            'role': 'error',
            'content': error.toString().replaceFirst('Exception: ', ''),
          }));
    } finally {
      if (mounted) {
        setState(() => _mengirim = false);
        _gulungKeBawah();
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFFFAF8FF),
        appBar: AppBar(
          backgroundColor: Colors.white,
          foregroundColor: AppColors.ink,
          titleSpacing: 0,
          title: Row(children: [
            Container(
              width: 38,
              height: 38,
              decoration: const BoxDecoration(
                  color: AppColors.sky100, shape: BoxShape.circle),
              child: const Icon(Icons.auto_awesome,
                  color: AppColors.primary, size: 20),
            ),
            const SizedBox(width: 10),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Asisten Buku',
                  style:
                      sans(15, weight: FontWeight.w700, color: AppColors.ink)),
              Text('Rekomendasi dari katalog Wilis',
                  style: sans(11, color: AppColors.muted)),
            ]),
          ]),
        ),
        body: Column(children: [
          Expanded(
            child: ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(14, 18, 14, 18),
              itemCount: _pesan.length + (_mengirim ? 1 : 0),
              itemBuilder: (context, index) {
                if (index == _pesan.length) return _gelembungMengetik();
                final item = _pesan[index];
                if (index == 0) return _saranAwal(item['content']!);
                return _gelembung(item);
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 9, 12, 9),
              decoration: const BoxDecoration(color: Colors.white, boxShadow: [
                BoxShadow(
                    color: Color(0x12000000),
                    blurRadius: 12,
                    offset: Offset(0, -3))
              ]),
              child: Row(children: [
                Expanded(
                  child: TextField(
                    controller: _input,
                    minLines: 1,
                    maxLines: 4,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _kirim(),
                    decoration: InputDecoration(
                      hintText: 'Apa yang sedang kamu pikirkan?',
                      hintStyle: sans(12, color: AppColors.muted),
                      filled: true,
                      fillColor: const Color(0xFFF2F3FF),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 11),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 44,
                  height: 44,
                  child: FilledButton(
                    onPressed: _mengirim ? null : () => _kirim(),
                    style: FilledButton.styleFrom(
                        shape: const CircleBorder(),
                        padding: EdgeInsets.zero,
                        backgroundColor: AppColors.primaryDark),
                    child: const Icon(Icons.send, size: 19),
                  ),
                ),
              ]),
            ),
          ),
        ]),
      );

  Widget _saranAwal(String salam) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _gelembung({'role': 'model', 'content': salam}),
        Padding(
          padding: const EdgeInsets.fromLTRB(42, 2, 10, 12),
          child: Wrap(spacing: 7, runSpacing: 7, children: [
            _chipSaran('Novel sejarah yang menarik'),
            _chipSaran('Buku kuliah di bawah Rp50.000'),
            _chipSaran('Buku yang cocok untuk pemula'),
          ]),
        ),
      ]);

  Widget _chipSaran(String teks) => ActionChip(
        label: Text(teks,
            style: sans(11,
                weight: FontWeight.w600, color: AppColors.primaryDark)),
        backgroundColor: AppColors.sky50,
        side: const BorderSide(color: AppColors.sky200),
        onPressed: _mengirim ? null : () => _kirim(teks),
      );

  Widget _gelembung(Map<String, String> item) {
    final role = item['role'];
    final milikSaya = role == 'user';
    final error = role == 'error';
    return Align(
      alignment: milikSaya ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints:
            BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.82),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: milikSaya
              ? AppColors.primaryDark
              : error
                  ? const Color(0xFFFFF1F0)
                  : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(17),
            topRight: const Radius.circular(17),
            bottomLeft: Radius.circular(milikSaya ? 17 : 5),
            bottomRight: Radius.circular(milikSaya ? 5 : 17),
          ),
          boxShadow: const [
            BoxShadow(
                color: Color(0x0C000000), blurRadius: 7, offset: Offset(0, 2))
          ],
        ),
        child: Text(item['content'] ?? '',
            style: sans(13.5,
                height: 1.5,
                color: milikSaya
                    ? Colors.white
                    : error
                        ? AppColors.like
                        : AppColors.ink)),
      ),
    );
  }

  Widget _gelembungMengetik() => Align(
        alignment: Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.only(bottom: 10, left: 4),
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
          decoration: BoxDecoration(
              color: Colors.white, borderRadius: BorderRadius.circular(16)),
          child: const SizedBox(
              width: 17,
              height: 17,
              child: CircularProgressIndicator(strokeWidth: 2)),
        ),
      );
}
