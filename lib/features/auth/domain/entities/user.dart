class User {
  final String nama;
  final String email;
  final String? fotoProfilUrl;

  const User({
    required this.nama,
    required this.email,
    this.fotoProfilUrl,
  });

  bool get isLoggedIn => email.isNotEmpty;

  static const guest = User(
    nama: 'Pengunjung Wilis',
    email: '',
    fotoProfilUrl: null,
  );
}
