import 'dart:io' show File;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/widgets.dart';

/// Penyedia gambar untuk foto yang baru dipilih lewat `image_picker`.
/// Android/iOS: path file biasa -> FileImage.
/// Web: URL `blob:` (dart:io File tidak didukung) -> NetworkImage.
ImageProvider<Object> fotoLokalProvider(String path) {
  if (kIsWeb) return NetworkImage(path);
  return FileImage(File(path));
}

Widget fotoLokal(
  String path, {
  double? width,
  double? height,
  BoxFit? fit,
}) =>
    Image(
      image: fotoLokalProvider(path),
      width: width,
      height: height,
      fit: fit,
    );