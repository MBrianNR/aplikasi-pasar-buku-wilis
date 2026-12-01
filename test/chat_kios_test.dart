import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wilis_mobile/core/di/injection.dart';
import 'package:wilis_mobile/features/chat/data/datasources/chat_local_datasource.dart';
import 'package:wilis_mobile/features/chat/data/repositories/chat_repository_impl.dart';
import 'package:wilis_mobile/features/chat/domain/entities/penjual_chat.dart';
import 'package:wilis_mobile/features/chat/domain/entities/pesan_chat.dart';
import 'package:wilis_mobile/features/chat/domain/usecases/kirim_pesan_usecase.dart';
import 'package:wilis_mobile/features/chat/presentation/pages/chat_kios_page.dart';
import 'package:wilis_mobile/features/kios/domain/usecases/get_daftar_kios_usecase.dart';
import 'package:wilis_mobile/features/kios/presentation/pages/denah_page.dart';

const _barokah = PenjualChat(kodeKios: 'A-04', nama: 'H. Ridwan', namaToko: 'Toko Barokah');
const _surya = PenjualChat(kodeKios: 'A-01', nama: 'Pak Surya', namaToko: 'Toko Surya');

void _layarPonsel(WidgetTester tester, {double tinggi = 2340}) {
  tester.view.physicalSize = Size(1080, tinggi);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
}

void main() {
  group('Chat kios (data)', () {
    late ChatLocalDataSourceImpl ds;

    setUp(() {
      ds = ChatLocalDataSourceImpl(jedaBalasan: Duration.zero);
    });

    test('setiap kios punya percakapan sendiri', () {
      expect(ds.getPesan(_barokah).length, 5); // contoh percakapan A-04
      expect(ds.getPesan(_surya).length, 1); // kios lain: hanya sapaan penjual

      ds.tambahPesanPengunjung('A-01', 'Halo', const []);
      expect(ds.getPesan(_surya).length, 2);
      expect(ds.getPesan(_barokah).length, 5); // tidak ikut berubah
    });

    test('pertanyaan jam buka dibalas dengan jam tutup kios', () async {
      ds.getPesan(_surya);
      final tanya = ds.tambahPesanPengunjung('A-01', 'Kios buka sampai jam berapa?', const []);
      final balasan = await ds.buatBalasan(_surya, tanya);

      expect(balasan, isNotNull);
      expect(balasan!.dariPengunjung, false);
      expect(balasan.isi, contains('18.00'));
      expect(tanya.status, StatusPesan.dibaca);
    });

    test('percakapan yang dihapus saat menunggu tidak dibalas', () async {
      ds.getPesan(_surya);
      final tanya = ds.tambahPesanPengunjung('A-01', 'Masih ada stok?', const []);
      final menunggu = ds.buatBalasan(_surya, tanya);
      ds.hapusPercakapan(_surya);

      expect(await menunggu, isNull);
      expect(ds.getPesan(_surya).length, 1);
    });

    test('pesan kosong tidak dikirim', () {
      final usecase = KirimPesanUseCase(ChatRepositoryImpl(ds));
      expect(usecase.execute(kodeKios: 'A-01', isi: '   '), isNull);
      expect(usecase.execute(kodeKios: 'A-01', isi: 'Halo'), isNotNull);
    });
  });

  group('Chat kios (tampilan)', () {
    setUp(() {
      Injection.init();
    });

    testWidgets('Tampil sesuai desain dan pesan terkirim mendapat balasan', (tester) async {
      // Layar dibuat tinggi supaya seluruh percakapan, termasuk chip tanggal, ikut dirender.
      _layarPonsel(tester, tinggi: 6000);
      final kios = Injection.get<GetDaftarKiosUseCase>().execute().firstWhere((k) => k.kode == 'A-04');

      await tester.pumpWidget(MaterialApp(home: ChatKiosPage(kios: kios)));
      await tester.pumpAndSettle();

      expect(find.text('H. Ridwan'), findsOneWidget);
      expect(find.text('Toko Barokah (Blok A-04)'), findsOneWidget);
      expect(find.text('Bumi Manusia (Edisi Pertama 1980)'), findsOneWidget);
      expect(find.text('Hari ini, Pasar Buku Wilis'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Terima kasih Pak');
      await tester.tap(find.byTooltip('Kirim'));
      await tester.pump();
      expect(find.text('Terima kasih Pak'), findsOneWidget);
      expect(find.text('sedang mengetik...'), findsWidgets);

      await tester.pump(const Duration(milliseconds: 1500));
      await tester.pumpAndSettle();
      expect(find.textContaining('Sama-sama'), findsOneWidget);
      expect(find.text('sedang mengetik...'), findsNothing);
    });

    testWidgets('Hubungi Penjual di Denah membuka chat kios terpilih', (tester) async {
      _layarPonsel(tester);
      await tester.pumpWidget(const MaterialApp(home: Scaffold(body: DenahPage())));
      await tester.pumpAndSettle();

      final tombol = find.text('Hubungi Penjual');
      await tester.ensureVisible(tombol);
      await tester.pumpAndSettle();
      await tester.tap(tombol);
      await tester.pumpAndSettle();

      expect(find.byType(ChatKiosPage), findsOneWidget);
      expect(find.text('H. Ridwan'), findsOneWidget);
    });
  });
}
