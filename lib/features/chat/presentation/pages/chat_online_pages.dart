import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../kios/domain/entities/kios.dart';
import '../../data/datasources/chat_remote_datasource.dart';
import '../../domain/entities/produk_chat.dart';
import '../widgets/gelembung_chat.dart' show ChipTanggal;

class ChatInboxPage extends StatefulWidget {
  const ChatInboxPage({super.key});
  @override State<ChatInboxPage> createState() => _ChatInboxPageState();
}

class _ChatInboxPageState extends State<ChatInboxPage> {
  final _api = Injection.get<ChatRemoteDataSource>();
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  String? _error;
  @override void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    try { final rows = await _api.daftarPercakapan(); if (mounted) setState(() { _items = rows; _error = null; _loading = false; }); }
    catch (e) { if (mounted) setState(() { _error = e.toString(); _loading = false; }); }
  }
  @override Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFFAF8FF),
    appBar: AppBar(title: const Text('Pesan Masuk'), backgroundColor: Colors.white, foregroundColor: AppColors.ink),
    body: _loading ? const Center(child: CircularProgressIndicator()) : _error != null
      ? _StateMessage(text: _error!, retry: _load)
      : _items.isEmpty ? const _StateMessage(text: 'Belum ada percakapan dengan kios Anda.')
      : RefreshIndicator(onRefresh: _load, child: ListView.separated(
          itemCount: _items.length, separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (context, i) {
            final row = _items[i];
            final kioskId = '${row['kios_id'] ?? ''}';
            final kioskName = '${row['nama_toko'] ?? 'Toko'}';
            final person = '${row['nama_lawan'] ?? 'Pengunjung'}';
            final kios = Kios(kode: kioskId, nama: kioskName, pemilik: person, spesialisasi: const [], jumlahArsip: '0', buka: true);
            return ListTile(
              leading: _chatAvatar('${row['foto_lawan'] ?? ''}', person, 48),
              title: Text(person, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text('${row['pesan_terakhir'] ?? 'Mulai percakapan'}', maxLines: 1, overflow: TextOverflow.ellipsis),
              trailing: Text(kioskId, style: const TextStyle(color: AppColors.primary)),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ChatOnlinePage(
                kios: kios,
                conversationId: int.tryParse('${row['id']}'),
                avatarUrl: row['foto_lawan'] as String?,
              ))).then((_) => _load()),
            );
          },
        )),
  );
}

class ChatOnlinePage extends StatefulWidget {
  final Kios kios;
  final int? conversationId;
  final ProdukChat? produk;
  final String? avatarUrl;
  const ChatOnlinePage({super.key, required this.kios, this.conversationId, this.produk, this.avatarUrl});
  @override State<ChatOnlinePage> createState() => _ChatOnlinePageState();
}

class _ChatOnlinePageState extends State<ChatOnlinePage> {
  final _api = Injection.get<ChatRemoteDataSource>();
  final _text = TextEditingController();
  final _scroll = ScrollController();
  final List<Map<String, dynamic>> _messages = [];
  late String _namaLawan;
  late String _namaToko;
  String? _fotoLawan;
  Timer? _timer;
  int? _conversationId;
  bool _loading = true, _sending = false;
  String? _error;
  @override void initState() {
    super.initState();
    _conversationId = widget.conversationId;
    _namaLawan = widget.kios.pemilik;
    _namaToko = widget.kios.nama;
    _fotoLawan = widget.avatarUrl;
    _open();
  }
  Future<void> _open() async {
    try {
      if (_conversationId == null) {
        final result = await _api.bukaPercakapan(widget.kios.kode);
        _conversationId = result['percakapan_id'] as int;
        final store = result['kios'];
        if (store is Map) {
          _namaLawan = '${store['pemilik'] ?? _namaLawan}';
          _namaToko = '${store['nama'] ?? _namaToko}';
          _fotoLawan = store['foto_profil_url'] as String? ?? _fotoLawan;
        }
      }
      await _refresh();
      if (!mounted) return;
      setState(() { _loading = false; _error = null; });
      _timer = Timer.periodic(const Duration(seconds: 4), (_) => _refresh());
    } catch (e) { if (mounted) setState(() { _loading = false; _error = e.toString(); }); }
  }
  Future<void> _refresh() async {
    final id = _conversationId;
    if (id == null) return;
    try {
      final rows = await _api.daftarPesan(id);
      if (!mounted) return;
      setState(() { _messages..clear()..addAll(rows); _error = null; });
      WidgetsBinding.instance.addPostFrameCallback((_) { if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent); });
    } catch (e) { if (mounted && _messages.isEmpty) setState(() => _error = e.toString()); }
  }
  Future<void> _send() async {
    final text = _text.text.trim();
    if (text.isEmpty || _sending || _conversationId == null) return;
    setState(() => _sending = true);
    _text.clear();
    try { await _api.kirimPesan(_conversationId!, text); await _refresh(); }
    catch (e) { if (mounted) { _text.text = text; ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()))); } }
    finally { if (mounted) setState(() => _sending = false); }
  }
  @override void dispose() { _timer?.cancel(); _text.dispose(); _scroll.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFFAF8FF),
    appBar: AppBar(
      backgroundColor: Colors.white, foregroundColor: AppColors.ink,
      titleSpacing: 0,
      title: Row(children: [
        _chatAvatar(_fotoLawan, _namaLawan, 42),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text(_namaLawan, maxLines: 1, overflow: TextOverflow.ellipsis, style: sans(15, weight: FontWeight.w700, color: AppColors.ink)),
          Text('$_namaToko (Blok ${widget.kios.kode})', maxLines: 1, overflow: TextOverflow.ellipsis, style: sans(11.5, color: AppColors.body)),
        ])),
      ]),
      actions: [PopupMenuButton<String>(
        onSelected: (value) { if (value == 'info') ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${widget.kios.nama} • Kios ${widget.kios.kode}'))); },
        itemBuilder: (_) => const [PopupMenuItem(value: 'info', child: Text('Info kios'))],
      )],
    ),
    body: Column(children: [
      if (widget.produk != null) _productCard(widget.produk!),
      Expanded(child: _loading ? const Center(child: CircularProgressIndicator()) : _error != null && _messages.isEmpty
        ? _StateMessage(text: _error!, retry: _open)
        : ListView.builder(controller: _scroll, padding: const EdgeInsets.fromLTRB(12, 14, 12, 18), itemCount: _messages.length + 1,
            itemBuilder: (context, i) {
              if (i == 0) return const Padding(padding: EdgeInsets.only(bottom: 12), child: ChipTanggal('Hari ini, Pasar Buku Wilis'));
              final m = _messages[i - 1];
              final mine = m['dari_saya'] == true || m['dari_saya'] == 1;
              return _messageBubble(m, mine);
            })),
      SafeArea(top: false, child: Container(
        decoration: const BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Color(0x12000000), blurRadius: 12, offset: Offset(0, -3))]),
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        child: Row(children: [
          Container(width: 40, height: 40, decoration: const BoxDecoration(color: Color(0xFFE7F4FF), shape: BoxShape.circle), child: IconButton(
            padding: EdgeInsets.zero, tooltip: 'Lampiran', icon: const Icon(Icons.add_circle_outline, color: AppColors.primary),
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Lampiran foto belum tersedia untuk chat online.'))),
          )),
          const SizedBox(width: 8),
          Expanded(child: TextField(controller: _text, minLines: 1, maxLines: 4, textInputAction: TextInputAction.newline,
            decoration: InputDecoration(hintText: 'Ketik pesan atau ajukan pertanyaan', hintStyle: sans(12.5, color: AppColors.muted), filled: true, fillColor: const Color(0xFFF2F3FF), border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide(color: const Color(0xFFD9DCEF))), contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10)))),
          const SizedBox(width: 7),
          SizedBox(width: 42, height: 42, child: FilledButton(
            style: FilledButton.styleFrom(shape: const CircleBorder(), padding: EdgeInsets.zero, backgroundColor: AppColors.primaryDark),
            onPressed: _sending ? null : _send, child: const Icon(Icons.send, size: 20),
          )),
        ]),
      )),
    ]),
  );

  Widget _productCard(ProdukChat product) => Container(
    margin: const EdgeInsets.fromLTRB(12, 10, 12, 0), padding: const EdgeInsets.all(8),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.sky200), boxShadow: const [BoxShadow(color: Color(0x08000000), blurRadius: 8)]),
    child: Row(children: [
      ClipRRect(borderRadius: BorderRadius.circular(9), child: SizedBox(width: 54, height: 48, child: product.gambar.startsWith('http')
        ? Image.network(product.gambar, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.book_outlined))
        : Image.asset(product.gambar, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.book_outlined)))),
      const SizedBox(width: 10),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(product.judul, maxLines: 1, overflow: TextOverflow.ellipsis, style: sans(12.5, weight: FontWeight.w600, color: AppColors.ink)),
        Text(product.harga, style: sans(15, weight: FontWeight.w800, color: AppColors.primary)),
      ])),
    ]),
  );

  Widget _messageBubble(Map<String, dynamic> message, bool mine) {
    final time = DateTime.tryParse('${message['dibuat_pada'] ?? ''}');
    final timeText = time == null ? '' : '${time.hour.toString().padLeft(2, '0')}.${time.minute.toString().padLeft(2, '0')}';
    final bubble = Container(
      constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.76),
      margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.fromLTRB(14, 11, 12, 7),
      decoration: BoxDecoration(
        color: mine ? AppColors.primaryDark : Colors.white,
        borderRadius: BorderRadius.only(topLeft: const Radius.circular(18), topRight: const Radius.circular(18), bottomLeft: Radius.circular(mine ? 18 : 5), bottomRight: Radius.circular(mine ? 5 : 18)),
        boxShadow: const [BoxShadow(color: Color(0x10000000), blurRadius: 8, offset: Offset(0, 3))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (!mine) Padding(padding: const EdgeInsets.only(bottom: 4), child: Text('${message['nama_pengirim'] ?? _namaLawan} ($_namaToko)', maxLines: 1, overflow: TextOverflow.ellipsis, style: sans(13, weight: FontWeight.w700, color: AppColors.primary))),
        Text('${message['isi'] ?? ''}', style: sans(14, height: 1.5, color: mine ? Colors.white : AppColors.ink)),
        Align(alignment: Alignment.bottomRight, child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(timeText, style: sans(10, color: mine ? Colors.white70 : AppColors.muted)),
          if (mine) ...[const SizedBox(width: 4), Icon(Icons.done_all, size: 13, color: Colors.white.withValues(alpha: 0.8))],
        ])),
      ]),
    );
    return Padding(padding: const EdgeInsets.symmetric(horizontal: 1), child: Row(
      mainAxisAlignment: mine ? MainAxisAlignment.end : MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (!mine) ...[Padding(padding: const EdgeInsets.only(bottom: 12, right: 7), child: _chatAvatar('${message['foto_profil_url'] ?? _fotoLawan ?? ''}', '${message['nama_pengirim'] ?? _namaLawan}', 30))],
        Flexible(child: bubble),
      ],
    ));
  }
}

Widget _chatAvatar(String? url, String name, double size) {
  final foto = url?.trim() ?? '';
  final kata = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
  final initial = kata.isEmpty ? '?' : kata.first.substring(0, 1).toUpperCase();
  final fallback = Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: const BoxDecoration(color: AppColors.sky100, shape: BoxShape.circle),
    child: Text(initial, style: sans(size * 0.42, weight: FontWeight.w800, color: AppColors.primary)),
  );
  if (!foto.startsWith('https://') && !foto.startsWith('http://')) return fallback;
  return ClipOval(child: Image.network(foto, width: size, height: size, fit: BoxFit.cover, errorBuilder: (_, __, ___) => fallback));
}

class _StateMessage extends StatelessWidget {
  final String text;
  final Future<void> Function()? retry;
  const _StateMessage({required this.text, this.retry});
  @override Widget build(BuildContext context) => Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
    Text(text, textAlign: TextAlign.center), if (retry != null) TextButton(onPressed: retry, child: const Text('Coba lagi')),
  ])));
}
