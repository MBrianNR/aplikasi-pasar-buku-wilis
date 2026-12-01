/// 2410 menjadi "2.410" (pemisah ribuan gaya Indonesia).
String formatRibuan(int n) {
  final s = n.toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
    buf.write(s[i]);
  }
  return buf.toString();
}

/// 14:05 menjadi "14.05" (pemisah titik gaya Indonesia).
String formatJam(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}.${t.minute.toString().padLeft(2, '0')}';
