import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../auth/data/datasources/auth_remote_datasource.dart';
import '../../../kios/domain/entities/kios.dart';
import '../../data/datasources/chat_remote_datasource.dart';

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
              leading: const CircleAvatar(child: Icon(Icons.person_outline)),
              title: Text(person, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text('${row['pesan_terakhir'] ?? 'Mulai percakapan'}', maxLines: 1, overflow: TextOverflow.ellipsis),
              trailing: Text(kioskId, style: const TextStyle(color: AppColors.primary)),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ChatOnlinePage(kios: kios, conversationId: int.tryParse('${row['id']}')))).then((_) => _load()),
            );
          },
        )),
  );
}

class ChatOnlinePage extends StatefulWidget {
  final Kios kios;
  final int? conversationId;
  const ChatOnlinePage({super.key, required this.kios, this.conversationId});
  @override State<ChatOnlinePage> createState() => _ChatOnlinePageState();
}

class _ChatOnlinePageState extends State<ChatOnlinePage> {
  final _api = Injection.get<ChatRemoteDataSource>();
  final _text = TextEditingController();
  final _scroll = ScrollController();
  final List<Map<String, dynamic>> _messages = [];
  Timer? _timer;
  int? _conversationId;
  bool _loading = true, _sending = false;
  String? _error;
  @override void initState() { super.initState(); _conversationId = widget.conversationId; _open(); }
  Future<void> _open() async {
    try {
      _conversationId ??= await _api.bukaPercakapan(widget.kios.kode);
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
    appBar: AppBar(title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(widget.kios.pemilik, style: const TextStyle(fontSize: 16)),
      Text('${widget.kios.nama} • ${widget.kios.kode}', style: const TextStyle(fontSize: 12)),
    ]), backgroundColor: Colors.white, foregroundColor: AppColors.ink),
    body: Column(children: [
      Expanded(child: _loading ? const Center(child: CircularProgressIndicator()) : _error != null && _messages.isEmpty
        ? _StateMessage(text: _error!, retry: _open)
        : ListView.builder(controller: _scroll, padding: const EdgeInsets.all(14), itemCount: _messages.length,
            itemBuilder: (context, i) {
              final m = _messages[i];
              final mine = m['dari_saya'] == true || m['dari_saya'] == 1;
              return Align(alignment: mine ? Alignment.centerRight : Alignment.centerLeft, child: Container(
                constraints: const BoxConstraints(maxWidth: 300), margin: const EdgeInsets.symmetric(vertical: 4), padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: mine ? const Color(0xFFD9FDD3) : Colors.white, borderRadius: BorderRadius.circular(14)),
                child: Text('${m['isi'] ?? ''}', style: const TextStyle(fontSize: 14)),
              ));
            })),
      SafeArea(top: false, child: Container(color: Colors.white, padding: const EdgeInsets.fromLTRB(10, 8, 10, 8), child: Row(children: [
        Expanded(child: TextField(controller: _text, minLines: 1, maxLines: 4, textInputAction: TextInputAction.newline, decoration: InputDecoration(hintText: 'Tulis pesan...', filled: true, fillColor: const Color(0xFFF5F6FA), border: OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: BorderSide.none), contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10)))),
        IconButton(onPressed: _sending ? null : _send, icon: const Icon(Icons.send_rounded, color: AppColors.primary)),
      ]))),
    ]),
  );
}

class _StateMessage extends StatelessWidget {
  final String text;
  final Future<void> Function()? retry;
  const _StateMessage({required this.text, this.retry});
  @override Widget build(BuildContext context) => Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
    Text(text, textAlign: TextAlign.center), if (retry != null) TextButton(onPressed: retry, child: const Text('Coba lagi')),
  ])));
}
