import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wilis_mobile/core/di/injection.dart';
import 'package:wilis_mobile/core/widgets/common_widgets.dart';
import 'package:wilis_mobile/features/auth/presentation/pages/akun_page.dart';
import 'package:wilis_mobile/features/auth/presentation/pages/splash_page.dart';
import 'package:wilis_mobile/features/buku/domain/entities/buku_temuan.dart';
import 'package:wilis_mobile/features/buku/presentation/pages/detail_buku_page.dart';
import 'package:wilis_mobile/features/buku/presentation/pages/tersimpan_page.dart';
import 'package:wilis_mobile/features/buku/presentation/pages/wishlist_page.dart';
import 'package:wilis_mobile/features/buku/presentation/viewmodels/koleksi_pribadi_viewmodel.dart';
import 'package:wilis_mobile/features/forum/presentation/widgets/notifikasi_popup.dart';

const _contohBuku = BukuTemuan(
  gambar: 'assets/images/buku_bumi_manusia.png',
  info: 'Stok 3',
  judul: 'Bumi Manusia',
  penulis: 'Pramoedya A.T.',
  harga: 'Rp 85.000',
  kios: 'Kios A-04',
  namaToko: 'Toko Buku Barokah',
);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    Injection.init();
  });

  test('KoleksiPribadiViewModel: bookmark buku/kios & wishlist bekerja dan menghitung estimasi', () async {
    final vm = Injection.get<KoleksiPribadiViewModel>();
    await vm.init();

    expect(vm.totalTersimpan, 0);
    expect(vm.totalWishlist, 0);

    expect(vm.toggleBukuTersimpan(_contohBuku), true);
    expect(vm.isBukuTersimpan(_contohBuku), true);
    expect(vm.toggleKiosTersimpan('A-04'), true);
    expect(vm.isKiosTersimpan('a-04'), true);
    expect(vm.totalTersimpan, 2);

    expect(vm.toggleWishlist(_contohBuku), true);
    expect(vm.isWishlist(_contohBuku), true);
    vm.tambahWishlistManual(
      judul: 'Babad Tanah Jawi',
      penulis: 'Balai Pustaka',
      perkiraanHarga: 'Rp 65.000',
      catatan: 'Cetakan lama',
    );
    expect(vm.totalWishlist, 2);
    expect(vm.estimasiTotalWishlist, 150000);

    expect(vm.toggleBukuTersimpan(_contohBuku), false);
    expect(vm.isBukuTersimpan(_contohBuku), false);
  });

  testWidgets('Mengetuk ikon Bookmark header membuka TersimpanPage dengan daftar buku & kios', (tester) async {
    final vm = Injection.get<KoleksiPribadiViewModel>();
    vm.toggleBukuTersimpan(_contohBuku);
    vm.toggleKiosTersimpan('A-04');

    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: WilisHeader(title: 'Akun'))));
    await tester.pumpAndSettle();

    expect(find.text('2'), findsOneWidget);
    await tester.tap(find.byTooltip('Tersimpan (2)'));
    await tester.pumpAndSettle();

    expect(find.byType(TersimpanPage), findsOneWidget);
    expect(find.text('Bumi Manusia'), findsOneWidget);
    await tester.tap(find.text('Kios (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Kios A-04'), findsOneWidget);
  });

  testWidgets('Mengetuk Wishlist di AkunPage membuka WishlistPage dan dapat menambah catatan', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: AkunPage())));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Wishlist'));
    await tester.pumpAndSettle();

    expect(find.byType(WishlistPage), findsOneWidget);
    expect(find.text('Wishlist masih kosong'), findsOneWidget);

    await tester.tap(find.text('Catat Buku Impian'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'Max Havelaar');
    await tester.enterText(find.byType(TextField).at(2), 'Rp 90.000');
    await tester.tap(find.text('Simpan ke Wishlist'));
    await tester.pumpAndSettle();

    expect(find.text('Max Havelaar'), findsOneWidget);
    expect(find.text('Rp 90.000'), findsOneWidget);
  });

  testWidgets('Pop-up pesan menampilkan kapsul animasi dengan teks terpusat', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (ctx) => Center(
              child: FilledButton(
                onPressed: () => pesan(ctx, '"Bumi Manusia" ditambahkan ke Wishlist.'),
                child: const Text('Tampilkan'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Tampilkan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 420));

    expect(find.text('"Bumi Manusia" ditambahkan ke Wishlist.'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 2400));
    expect(find.text('"Bumi Manusia" ditambahkan ke Wishlist.'), findsNothing);
  });

  testWidgets('DetailBukuPage menampilkan Wishlist & Simpan di bawah tanpa Share di atas', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: DetailBukuPage(buku: _contohBuku)));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.share_outlined), findsNothing);
    expect(find.byIcon(Icons.favorite_border), findsOneWidget);
    expect(find.byIcon(Icons.bookmark_border), findsOneWidget);

    await tester.tap(find.byIcon(Icons.favorite_border));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 420));
    expect(find.text('"Bumi Manusia" ditambahkan ke Wishlist.'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.bookmark_border));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 420));
    expect(find.text('"Bumi Manusia" disimpan ke Daftar Tersimpan.'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 2400));
  });

  testWidgets('Pop-up topik Forum mengarah tepat ke tab Forum di bilah navigasi bawah', (tester) async {
    final tabKeys = List.generate(6, (_) => GlobalKey());

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (ctx) => Center(
              child: FilledButton(
                onPressed: () => pesan(ctx, 'Topik berhasil diterbitkan.', targetKey: tabKeys[3]),
                child: const Text('Terbitkan'),
              ),
            ),
          ),
          bottomNavigationBar: WilisBottomNav(index: 3, onTap: (_) {}, tabKeys: tabKeys),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Terbitkan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 420));

    final popupFinder = find.text('Topik berhasil diterbitkan.');
    expect(popupFinder, findsOneWidget);

    final forumCenter = tester.getCenter(find.byKey(tabKeys[3]));
    final popupCenter = tester.getCenter(popupFinder);
    expect(popupCenter.dx, closeTo(forumCenter.dx, 20));
    expect(popupCenter.dy, lessThan(tester.getTopLeft(find.byKey(tabKeys[3])).dy));

    await tester.pump(const Duration(milliseconds: 2400));
  });

  testWidgets('showNotifikasiPopup menyesuaikan ukuran bar pendek & menyingkat teks panjang',
      (tester) async {
    bool? hasilPendek;
    bool? hasilPanjang;
    const teksPanjang = 'apakah ada buku metodologi mesin dan buku teknik industri lainnya di Pasar Wilis?';

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (ctx) => Column(children: [
              ElevatedButton(
                onPressed: () async {
                  hasilPendek = await showNotifikasiPopup(
                    ctx,
                    nama: 'Adi',
                    isi: 'tes',
                    waktu: '15.54',
                  );
                },
                child: const Text('Pendek'),
              ),
              ElevatedButton(
                onPressed: () async {
                  hasilPanjang = await showNotifikasiPopup(
                    ctx,
                    nama: 'Ridho Idho',
                    isi: teksPanjang,
                    waktu: '15.54',
                  );
                },
                child: const Text('Panjang'),
              ),
            ]),
          ),
        ),
      ),
    );

    // 1. Pesan pendek -> bar lebih ramping dari batas maksimal (364px)
    await tester.tap(find.text('Pendek'));
    await tester.pumpAndSettle();

    final bannerKey = find.byKey(const ValueKey('forum_ios_notifikasi_banner'));
    expect(bannerKey, findsOneWidget);
    final sizePendek = tester.getSize(bannerKey);
    expect(sizePendek.width, lessThan(364));

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    expect(hasilPendek, isFalse);

    // 2. Pesan panjang -> bar tetap dibatasi lebarnya & tinggi tetap ringkas 1 baris dengan ellipsis
    await tester.tap(find.text('Panjang'));
    await tester.pumpAndSettle();

    final sizePanjang = tester.getSize(bannerKey);
    expect(sizePanjang.width, greaterThan(sizePendek.width));
    expect(sizePanjang.width, lessThanOrEqualTo(364));
    expect(sizePanjang.height, closeTo(sizePendek.height, 4));
    final textWidget = tester.widget<Text>(find.text(teksPanjang));
    expect(textWidget.maxLines, 1);
    expect(textWidget.overflow, TextOverflow.ellipsis);

    await tester.tap(find.text('Lihat'));
    await tester.pumpAndSettle();
    expect(hasilPanjang, isTrue);
  });

  testWidgets('SplashPage merotasi ketiga bola aksen mengikuti animasi loading', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SplashPage()));
    await tester.pump();

    expect(find.text('Pasar Buku Wilis'), findsOneWidget);
    expect(find.text('Jalan Simpang Wilis Indah • Malang'), findsOneWidget);

    final pinkAwal = tester.getCenter(find.byKey(const ValueKey('splash_orb_pink')));
    final cyanAwal = tester.getCenter(find.byKey(const ValueKey('splash_orb_cyan')));
    final royalAwal = tester.getCenter(find.byKey(const ValueKey('splash_orb_royal')));
    final fillAwal = tester.getSize(find.byKey(const ValueKey('splash_loading_fill'))).width;
    expect(fillAwal, closeTo(0.0, 1.0));

    await tester.pump(const Duration(milliseconds: 900));
    final pinkTengah = tester.getCenter(find.byKey(const ValueKey('splash_orb_pink')));
    final cyanTengah = tester.getCenter(find.byKey(const ValueKey('splash_orb_cyan')));
    final royalTengah = tester.getCenter(find.byKey(const ValueKey('splash_orb_royal')));
    final fillTengah = tester.getSize(find.byKey(const ValueKey('splash_loading_fill'))).width;

    expect((pinkTengah - pinkAwal).distance, greaterThan(10));
    expect((cyanTengah - cyanAwal).distance, greaterThan(10));
    expect((royalTengah - royalAwal).distance, greaterThan(10));
    expect(fillTengah, greaterThan(fillAwal));

    await tester.pump(const Duration(milliseconds: 1100));
    final fillLanjut = tester.getSize(find.byKey(const ValueKey('splash_loading_fill'))).width;
    expect(fillLanjut, greaterThan(fillTengah));

    await tester.pump(const Duration(milliseconds: 1200));
    await tester.pumpAndSettle();
  });
}
