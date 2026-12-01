import '../../domain/entities/user.dart';

class UserModel extends User {
  const UserModel({
    required super.nama,
    required super.email,
    super.fotoProfilUrl,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
        nama: json['nama'] as String? ?? 'Pengunjung Wilis',
        email: json['email'] as String? ?? '',
        fotoProfilUrl: (json['foto_profil_url'] ?? json['fotoProfilUrl']) as String?,
      );

  Map<String, dynamic> toJson() => {
        'nama': nama,
        'email': email,
        'foto_profil_url': fotoProfilUrl,
      };
}
