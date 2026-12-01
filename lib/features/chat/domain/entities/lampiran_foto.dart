import 'dart:typed_data';

/// Foto yang dilampirkan pada pesan: dari aset (data contoh) atau hasil kamera/galeri.
class LampiranFoto {
  final String? aset;
  final Uint8List? bytes;
  final String label;

  const LampiranFoto({this.aset, this.bytes, this.label = ''});
}
