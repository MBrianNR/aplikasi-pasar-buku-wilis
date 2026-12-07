import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/common_widgets.dart' show pesan;
import '../../../forum/domain/entities/post_forum.dart';
import '../../../forum/presentation/widgets/forum_notifier.dart';
import '../../../kios/domain/entities/kios.dart';
import '../../data/datasources/chat_remote_datasource.dart';
import '../../domain/entities/produk_chat.dart';
import 'asisten_rekomendasi_page.dart';
import '../widgets/chip_tanggal.dart';
import '../widgets/lampiran_foto_sheet.dart';

Future<void> showChatNotifications(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ChatNotificationsSheet(parentContext: context),
    );

class ChatNotificationsBell extends StatefulWidget {
  final Color color;
  const ChatNotificationsBell({super.key, this.color = AppColors.ink});

  @override
  State<ChatNotificationsBell> createState() => _ChatNotificationsBellState();
}

class _ChatNotificationsBellState extends State<ChatNotificationsBell> {
  final _api = Injection.get<ChatRemoteDataSource>();
  Timer? _timer;
  int _unread = 0;
  bool _loadingCount = false;

  @override
  void initState() {
    super.initState();
    _refreshUnread();
    _timer = Timer.periodic(const Duration(seconds: 10), (_) => _refreshUnread());
  }

  Future<void> _refreshUnread() async {
    if (_loadingCount) return;
    _loadingCount = true;
    try {
      final conversations = await _api.daftarPercakapan();
      final unread = conversations.fold<int>(
        0,
        (total, row) => total + (int.tryParse('${row['jumlah_belum_dibaca'] ?? 0}') ?? 0),
      );
      if (mounted && unread != _unread) setState(() => _unread = unread);
    } catch (_) {
      // Keep the last known count during temporary network failures.
    } finally {
      _loadingCount = false;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: 'Notifikasi',
        onPressed: () {
          if (ForumNotifier.baru.value != null) {
            ForumNotifier.tampilkan(context);
          } else {
            showChatNotifications(context).then((_) => _refreshUnread());
          }
        },
        icon: ValueListenableBuilder<PostForum?>(
          valueListenable: ForumNotifier.baru,
          builder: (_, topikBaru, __) => Stack(clipBehavior: Clip.none, children: [
          Icon(Icons.notifications_none, color: widget.color),
          if (_unread > 0 || topikBaru != null)
            Positioned(
              right: 0,
              top: 0,
              child: Container(
                width: 9,
                height: 9,
                decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
              ),
            ),
        ]),
        ),
      );
}

class _ChatNotificationsSheet extends StatefulWidget {
  final BuildContext parentContext;
  const _ChatNotificationsSheet({required this.parentContext});

  @override
  State<_ChatNotificationsSheet> createState() => _ChatNotificationsSheetState();
}

class _ChatNotificationsSheetState extends State<_ChatNotificationsSheet> {
  final _api = Injection.get<ChatRemoteDataSource>();
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final rows = await _api.daftarPercakapan();
      if (!mounted) return;
      setState(() {
        _items = rows.where((row) => '${row['pesan_terakhir'] ?? ''}'.trim().isNotEmpty).toList();
        _error = null;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  void _openConversation(Map<String, dynamic> row) {
    final kioskId = '${row['kios_id'] ?? ''}';
    final kiosk = Kios(
      kode: kioskId,
      nama: '${row['nama_toko'] ?? 'Toko'}',
      pemilik: '${row['nama_lawan'] ?? 'Pengunjung'}',
      spesialisasi: const [],
      jumlahArsip: '0',
      buka: true,
    );
    final route = MaterialPageRoute(
      builder: (_) => ChatOnlinePage(
        kios: kiosk,
        conversationId: int.tryParse('${row['id']}'),
        avatarUrl: row['foto_lawan'] as String?,
        lawanNamaToko: row['nama_toko_lawan'] as String?,
        lawanKodeKios: row['kios_lawan_id'] as String?,
      ),
    );
    Navigator.of(context).pop();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.parentContext.mounted) Navigator.of(widget.parentContext).push(route);
    });
  }

  void _openAssistant() {
    Navigator.of(context).pop();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.parentContext.mounted) AsistenRekomendasiPage.buka(widget.parentContext);
    });
  }

  @override
  Widget build(BuildContext context) => SafeArea(
        top: false,
        child: Container(
          height: MediaQuery.sizeOf(context).height * 0.72,
          decoration: const BoxDecoration(
            color: AppColors.surfaceLow,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(children: [
            const SizedBox(height: 10),
            Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.outlineSoft, borderRadius: BorderRadius.circular(4))),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 10, 10),
              child: Row(children: [
                Expanded(child: Text('Notifikasi', style: serif(20, color: AppColors.ink))),
                IconButton(tooltip: 'Asisten rekomendasi buku', onPressed: _openAssistant, icon: const Icon(Icons.auto_awesome, color: AppColors.primary)),
                IconButton(tooltip: 'Tutup', onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded)),
              ]),
            ),
            const Divider(height: 1, color: AppColors.outlineSoft),
            Expanded(child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? _StateMessage(text: _error!, retry: _load)
                    : _items.isEmpty
                        ? const _StateMessage(text: 'Belum ada notifikasi.')
                        : RefreshIndicator(
                            onRefresh: _load,
                            child: ListView.separated(
                              itemCount: _items.length,
                              separatorBuilder: (_, __) => const Divider(height: 1, indent: 68),
                              itemBuilder: (context, index) {
                                final row = _items[index];
                                final name = '${row['nama_lawan'] ?? 'Pengguna'}';
                                final store = '${row['nama_toko_lawan'] ?? ''}'.trim();
                                final preview = formatRingkasanPesanChat('${row['pesan_terakhir'] ?? ''}');
                                final unread = int.tryParse('${row['jumlah_belum_dibaca'] ?? 0}') ?? 0;
                                return ListTile(
                                  leading: _chatAvatar(row['foto_lawan'] as String?, name, 44),
                                  title: Text(store.isEmpty ? name : '$name · $store', maxLines: 1, overflow: TextOverflow.ellipsis, style: sans(14, weight: FontWeight.w700, color: AppColors.ink)),
                                  subtitle: Text(preview, maxLines: 2, overflow: TextOverflow.ellipsis, style: sans(12, color: AppColors.body)),
                                  trailing: unread > 0
                                      ? Container(width: 20, height: 20, alignment: Alignment.center, decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle), child: Text('$unread', style: sans(10, weight: FontWeight.w700, color: Colors.white)))
                                      : const Icon(Icons.chevron_right, color: AppColors.muted),
                                  onTap: () => _openConversation(row),
                                );
                              },
                            ),
                          )),
          ]),
        ),
      );
}

class ChatOnlinePage extends StatefulWidget {
  final Kios kios;
  final int? conversationId;
  final ProdukChat? produk;
  final String? avatarUrl;
  final String? lawanNamaToko;
  final String? lawanKodeKios;
  const ChatOnlinePage({super.key, required this.kios, this.conversationId, this.produk, this.avatarUrl, this.lawanNamaToko, this.lawanKodeKios});
  @override State<ChatOnlinePage> createState() => _ChatOnlinePageState();
}

class _ChatOnlinePageState extends State<ChatOnlinePage> {
  final _api = Injection.get<ChatRemoteDataSource>();
  final _text = TextEditingController();
  final _scroll = ScrollController();
  final List<Map<String, dynamic>> _messages = [];
  late String _namaLawan;
  String? _namaToko;
  String? _kodeKiosLawan;
  String? _fotoLawan;
  Timer? _timer;
  int? _conversationId;
  bool _loading = true, _sending = false;
  String? _error;
  ResolusiFotoChat _resolusiTerakhir = ResolusiFotoChat.tinggi;
  @override void initState() {
    super.initState();
    _conversationId = widget.conversationId;
    _namaLawan = widget.kios.pemilik;
    _namaToko = widget.lawanNamaToko;
    _kodeKiosLawan = widget.lawanKodeKios;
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
          _kodeKiosLawan = '${store['id'] ?? _kodeKiosLawan}';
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
      final jumlahBerubah = rows.length != _messages.length;
      setState(() { _messages..clear()..addAll(rows); _error = null; });
      if (jumlahBerubah) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
        });
      }
    } catch (e) { if (mounted && _messages.isEmpty) setState(() => _error = e.toString()); }
  }
  Future<void> _lampirkanFoto() async {
    if (_sending || _conversationId == null) return;
    final pilihan = await pilihFotoChat(context, resolusiAwal: _resolusiTerakhir);
    if (pilihan == null || !mounted) return;
    if (pilihan.bytes.length > 5 * 1024 * 1024) {
      pesan(context, 'Ukuran foto melebihi batas 5 MB. Pilih Resolusi Rendah atau foto lain.');
      return;
    }
    _resolusiTerakhir = pilihan.resolusi;
    final hasil = await bukaPratinjauKirimFoto(
      context,
      foto: pilihan,
      penerima: _namaLawan,
      captionAwal: _text.text.trim(),
    );
    if (hasil == null || !mounted) return;
    if (hasil.caption.length > 3600) {
      pesan(context, 'Keterangan foto terlalu panjang (maks. 3.600 karakter).');
      return;
    }
    _text.clear();
    setState(() => _sending = true);
    try {
      final url = await _api.uploadFotoChat(hasil.foto.berkas.path);
      final payload = encodePesanFotoChat(
        url: url,
        resolusi: hasil.foto.resolusi,
        caption: hasil.caption,
      );
      await _api.kirimPesan(_conversationId!, payload);
      await _refresh();
    } catch (e) {
      if (mounted) {
        if (hasil.caption.isNotEmpty) _text.text = hasil.caption;
        pesan(context, e.toString());
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _send() async {
    final text = _text.text.trim();
    if (text.isEmpty || _sending || _conversationId == null) return;
    setState(() => _sending = true);
    _text.clear();
    try {
      await _api.kirimPesan(_conversationId!, text);
      await _refresh();
    } catch (e) {
      if (mounted) {
        _text.text = text;
        pesan(context, e.toString());
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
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
          if (_namaToko != null && _namaToko!.trim().isNotEmpty && _kodeKiosLawan != null && _kodeKiosLawan!.trim().isNotEmpty)
            Text('$_namaToko (Blok $_kodeKiosLawan)', maxLines: 1, overflow: TextOverflow.ellipsis, style: sans(11.5, color: AppColors.body)),
        ])),
      ]),
      actions: [PopupMenuButton<String>(
        onSelected: (value) { if (value == 'info') pesan(context, '${widget.kios.nama} • Kios ${widget.kios.kode}'); },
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
            padding: EdgeInsets.zero, tooltip: 'Lampirkan foto', icon: const Icon(Icons.add_circle_outline, color: AppColors.primary),
            onPressed: _sending ? null : _lampirkanFoto,
          )),
          const SizedBox(width: 8),
          Expanded(child: TextField(controller: _text, minLines: 1, maxLines: 4, textInputAction: TextInputAction.newline,
            decoration: InputDecoration(
              hintText: 'Ketik pesan atau ajukan pertanyaan',
              hintStyle: sans(12.5, color: AppColors.muted),
              filled: true,
              fillColor: const Color(0xFFF2F3FF),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: const BorderSide(color: Color(0xFFD9DCEF))),
              contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
            ))),
          const SizedBox(width: 7),
          SizedBox(width: 42, height: 42, child: FilledButton(
            style: FilledButton.styleFrom(shape: const CircleBorder(), padding: EdgeInsets.zero, backgroundColor: AppColors.primaryDark),
            onPressed: _sending ? null : _send,
            child: _sending
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white))
                : const Icon(Icons.send, size: 20),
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
    final epochMs = num.tryParse('${message['dibuat_pada_epoch_ms'] ?? ''}');
    final time = epochMs == null
        ? DateTime.tryParse('${message['dibuat_pada'] ?? ''}')
        : DateTime.fromMillisecondsSinceEpoch(epochMs.toInt(), isUtc: true).toLocal();
    final timeText = time == null ? '' : '${time.hour.toString().padLeft(2, '0')}.${time.minute.toString().padLeft(2, '0')}';
    final rawText = '${message['isi'] ?? ''}';
    final fotoPesan = parsePesanFotoChat(rawText);
    final senderName = message['nama_toko_pengirim'] is String && (message['nama_toko_pengirim'] as String).trim().isNotEmpty
        ? '${message['nama_pengirim'] ?? _namaLawan} (${message['nama_toko_pengirim']})'
        : '${message['nama_pengirim'] ?? _namaLawan}';
    final size = MediaQuery.sizeOf(context);
    final bubble = Container(
      constraints: BoxConstraints(maxWidth: size.width * 0.76),
      margin: const EdgeInsets.only(bottom: 10),
      padding: fotoPesan != null ? const EdgeInsets.all(4) : const EdgeInsets.fromLTRB(14, 11, 12, 7),
      decoration: BoxDecoration(
        color: mine ? AppColors.primaryDark : Colors.white,
        borderRadius: BorderRadius.only(topLeft: const Radius.circular(18), topRight: const Radius.circular(18), bottomLeft: Radius.circular(mine ? 18 : 5), bottomRight: Radius.circular(mine ? 5 : 18)),
        boxShadow: const [BoxShadow(color: Color(0x10000000), blurRadius: 8, offset: Offset(0, 3))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        if (!mine)
          Padding(
            padding: fotoPesan != null ? const EdgeInsets.fromLTRB(8, 5, 8, 6) : const EdgeInsets.only(bottom: 4),
            child: Text(senderName, maxLines: 1, overflow: TextOverflow.ellipsis, style: sans(13, weight: FontWeight.w700, color: AppColors.primary)),
          ),
        if (fotoPesan != null) ...[
          GestureDetector(
            onTap: () => tampilkanFotoPenuh(
              context,
              image: Image.network(fotoPesan.url, fit: BoxFit.contain),
              pengirim: mine ? 'Anda' : senderName,
              waktu: timeText,
              badge: fotoPesan.labelLengkap,
              caption: fotoPesan.caption,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: size.width * 0.72,
                  maxHeight: size.height * 0.56,
                ),
                child: Stack(children: [
                  Image.network(
                    fotoPesan.url,
                    fit: BoxFit.contain,
                    loadingBuilder: (_, child, progress) => progress == null
                        ? child
                        : Container(
                            width: 220,
                            height: 280,
                            color: mine ? Colors.white.withValues(alpha: 0.14) : AppColors.sky50,
                            alignment: Alignment.center,
                            child: CircularProgressIndicator(strokeWidth: 2, color: mine ? Colors.white : AppColors.primary),
                          ),
                    errorBuilder: (_, __, ___) => Container(
                      width: 220,
                      height: 160,
                      color: mine ? Colors.white.withValues(alpha: 0.12) : AppColors.sky50,
                      alignment: Alignment.center,
                      child: Icon(Icons.broken_image_outlined, color: mine ? Colors.white70 : AppColors.muted),
                    ),
                  ),
                  const Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: 44,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0x00000000), Color(0x88000000)],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 8,
                    bottom: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.56),
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: Text(fotoPesan.labelResolusi, style: sans(10, weight: FontWeight.w700, color: Colors.white)),
                    ),
                  ),
                  if (fotoPesan.caption.isEmpty)
                    Positioned(
                      right: 8,
                      bottom: 6,
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Text(timeText, style: sans(10.5, weight: FontWeight.w500, color: Colors.white)),
                        if (mine) ...[const SizedBox(width: 4), Icon(Icons.done_all, size: 13.5, color: AppColors.sky200)],
                      ]),
                    ),
                ]),
              ),
            ),
          ),
          if (fotoPesan.caption.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 7, 8, 2),
              child: Text(fotoPesan.caption, style: sans(14, height: 1.45, color: mine ? Colors.white : AppColors.ink)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 4),
              child: Align(
                alignment: Alignment.bottomRight,
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(timeText, style: sans(10, color: mine ? Colors.white70 : AppColors.muted)),
                  if (mine) ...[const SizedBox(width: 4), Icon(Icons.done_all, size: 13, color: Colors.white.withValues(alpha: 0.8))],
                ]),
              ),
            ),
          ],
        ] else ...[
          Text(rawText, style: sans(14, height: 1.5, color: mine ? Colors.white : AppColors.ink)),
          Align(alignment: Alignment.bottomRight, child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(timeText, style: sans(10, color: mine ? Colors.white70 : AppColors.muted)),
            if (mine) ...[const SizedBox(width: 4), Icon(Icons.done_all, size: 13, color: Colors.white.withValues(alpha: 0.8))],
          ])),
        ],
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
