import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:wilis_mobile/features/chat/presentation/widgets/lampiran_foto_sheet.dart';

class _FakeImagePicker extends ImagePicker {
  ImageSource? lastSource;
  int? lastQuality;
  double? lastMaxWidth;
  double? lastMaxHeight;

  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async {
    lastSource = source;
    lastQuality = imageQuality;
    lastMaxWidth = maxWidth;
    lastMaxHeight = maxHeight;
    return XFile.fromData(
      Uint8List.fromList(const [0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10]),
      name: 'contoh.jpg',
      mimeType: 'image/jpeg',
    );
  }
}

void main() {
  test('Codec pesan foto chat menyandikan dan mengurai resolusi HD, Rendah, dan caption', () {
    const url = 'https://example.public.blob.vercel-storage.com/uploads/buku/1/tes.jpg';

    final hdTanpaCaption = encodePesanFotoChat(url: url, resolusi: ResolusiFotoChat.tinggi);
    expect(hdTanpaCaption, '[Foto HD] $url');
    final parsedHd = parsePesanFotoChat(hdTanpaCaption);
    expect(parsedHd, isNotNull);
    expect(parsedHd!.labelResolusi, 'HD');
    expect(parsedHd.url, url);
    expect(parsedHd.caption, isEmpty);
    expect(formatRingkasanPesanChat(hdTanpaCaption), '📷 Foto HD');

    final rendahDenganCaption = encodePesanFotoChat(
      url: url,
      resolusi: ResolusiFotoChat.rendah,
      caption: 'Sampul bagian depan',
    );
    final parsedRendah = parsePesanFotoChat(rendahDenganCaption);
    expect(parsedRendah, isNotNull);
    expect(parsedRendah!.labelResolusi, 'Rendah');
    expect(parsedRendah.caption, 'Sampul bagian depan');
    expect(formatRingkasanPesanChat(rendahDenganCaption), '📷 Foto Rendah · Sampul bagian depan');

    expect(parsePesanFotoChat('Halo kak, buku ini masih ada?'), isNull);
    expect(formatRingkasanPesanChat('Halo kak, buku ini masih ada?'), 'Halo kak, buku ini masih ada?');
  });

  testWidgets('pilihFotoChat membolehkan pilih Resolusi Tinggi & Rendah sebelum Kamera/Galeri',
      (tester) async {
    final picker = _FakeImagePicker();
    FotoChatTerpilih? hasil;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => Column(children: [
              ElevatedButton(
                onPressed: () async {
                  hasil = await pilihFotoChat(context, picker: picker);
                },
                child: const Text('Buka Lampiran'),
              ),
            ]),
          ),
        ),
      ),
    );

    // 1. Pilih Resolusi Rendah + Galeri
    await tester.tap(find.text('Buka Lampiran'));
    await tester.pumpAndSettle();

    expect(find.text('Resolusi Tinggi'), findsOneWidget);
    expect(find.text('Resolusi Rendah'), findsOneWidget);

    await tester.tap(find.text('Resolusi Rendah'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pilih dari galeri'));
    await tester.pumpAndSettle();

    expect(hasil, isNotNull);
    expect(hasil!.resolusi, ResolusiFotoChat.rendah);
    expect(picker.lastSource, ImageSource.gallery);
    expect(picker.lastQuality, 45);
    expect(picker.lastMaxWidth, 720);
    expect(picker.lastMaxHeight, 720);

    // 2. Pilih Resolusi Tinggi + Kamera
    hasil = null;
    await tester.tap(find.text('Buka Lampiran'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ambil foto dari kamera'));
    await tester.pumpAndSettle();

    expect(hasil, isNotNull);
    expect(hasil!.resolusi, ResolusiFotoChat.tinggi);
    expect(picker.lastSource, ImageSource.camera);
    expect(picker.lastQuality, 92);
    expect(picker.lastMaxWidth, 2048);
    expect(picker.lastMaxHeight, 2048);
  });

  testWidgets('Pratinjau kirim foto layar penuh dan penampil foto penuh bergaya WhatsApp bekerja',
      (tester) async {
    // 1x1 PNG valid agar Image.memory dapat dirender di widget test.
    final pngBytes = Uint8List.fromList(const [
      0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
      0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
      0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
      0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
      0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
      0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
      0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
      0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
      0x42, 0x60, 0x82,
    ]);
    final sampleFoto = FotoChatTerpilih(
      berkas: XFile.fromData(pngBytes, name: 'tes.png', mimeType: 'image/png'),
      bytes: pngBytes,
      resolusi: ResolusiFotoChat.tinggi,
    );
    HasilKirimFotoChat? hasilKirim;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => Column(children: [
              ElevatedButton(
                onPressed: () async {
                  hasilKirim = await bukaPratinjauKirimFoto(
                    context,
                    foto: sampleFoto,
                    penerima: 'Kulooridhoo',
                  );
                },
                child: const Text('Buka Pratinjau Kirim'),
              ),
              ElevatedButton(
                onPressed: () => tampilkanFotoPenuh(
                  context,
                  image: Image.memory(pngBytes, fit: BoxFit.contain),
                  pengirim: 'Kulooridhoo',
                  waktu: '15.27',
                  badge: 'Resolusi Tinggi (HD)',
                  caption: 'Foto sampul buku',
                ),
                child: const Text('Buka Foto Penuh'),
              ),
            ]),
          ),
        ),
      ),
    );

    // Uji layar penuh kirim foto
    await tester.tap(find.text('Buka Pratinjau Kirim'));
    await tester.pumpAndSettle();

    expect(find.text('Kulooridhoo'), findsOneWidget);
    expect(find.text('Tambahkan keterangan...'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Ini sampulnya kak');
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pumpAndSettle();

    expect(hasilKirim, isNotNull);
    expect(hasilKirim!.caption, 'Ini sampulnya kak');

    // Uji layar penuh lihat foto
    await tester.tap(find.text('Buka Foto Penuh'));
    await tester.pumpAndSettle();

    expect(find.text('Kulooridhoo'), findsOneWidget);
    expect(find.text('15.27'), findsOneWidget);
    expect(find.text('Foto sampul buku'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();
  });
}
