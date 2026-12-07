import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';

class HalamanMenuAkunPage extends StatelessWidget {
  final String judul;

  const HalamanMenuAkunPage({super.key, required this.judul});

  String get _pengantar => switch (judul) {
        'Info Berbelanja' =>
          'Temukan buku di katalog Pasar Buku Wilis dan hubungi kios untuk memastikan ketersediaannya.',
        'Syarat & Ketentuan' =>
          'Dengan menggunakan aplikasi Pasar Buku Wilis, Anda menyetujui ketentuan penggunaan berikut.',
        'Kebijakan Privasi' =>
          'Kami menggunakan data seperlunya untuk menjalankan layanan Pasar Buku Wilis dan menjaga akun Anda.',
        _ => judul,
      };

  List<({String judul, String isi})> get _bagian => switch (judul) {
        'Info Berbelanja' => const [
            (
              judul: 'Cari dan pilih buku',
              isi: 'Jelajahi buku melalui Beranda dan Kategori Buku. Buka detail buku untuk melihat informasi, harga, stok, dan kios yang menjualnya.',
            ),
            (
              judul: 'Konfirmasi harga dan stok',
              isi: 'Informasi katalog diperbarui oleh pemilik kios dan dapat berubah. Hubungi penjual untuk memastikan harga, stok, serta kondisi buku sebelum datang atau membeli.',
            ),
            (
              judul: 'Hubungi penjual',
              isi: 'Gunakan fitur chat atau WhatsApp pada profil kios untuk bertanya dan menyepakati transaksi langsung dengan penjual. Aplikasi belum menyediakan checkout, pembayaran, atau pengiriman.',
            ),
            (
              judul: 'Kunjungi kios',
              isi: 'Gunakan Denah Pasar untuk menemukan lokasi kios. Perhatikan status dan jam operasional yang tercantum karena dapat berubah.',
            ),
          ],
        'Syarat & Ketentuan' => const [
            (
              judul: 'Akun dan penggunaan',
              isi: 'Gunakan informasi akun yang benar, jaga kerahasiaan akses akun, dan gunakan aplikasi secara wajar serta sesuai hukum yang berlaku.',
            ),
            (
              judul: 'Informasi buku dan kios',
              isi: 'Katalog dan profil kios diisi oleh pemilik kios. Pengguna perlu mengonfirmasi harga, stok, kondisi buku, dan jam buka langsung kepada kios.',
            ),
            (
              judul: 'Transaksi',
              isi: 'Pembayaran, pengambilan, pengiriman, pembatalan, dan penyelesaian kendala transaksi disepakati langsung antara pembeli dan penjual. Aplikasi tidak memproses pembayaran.',
            ),
            (
              judul: 'Konten dan perilaku',
              isi: 'Jangan mengirim informasi palsu, konten yang melanggar hukum, atau pesan yang mengganggu pengguna lain. Pastikan Anda berhak menggunakan foto dan materi yang diunggah.',
            ),
            (
              judul: 'Penempatan kios',
              isi: 'Calon pemilik dapat memilih kios yang tersedia saat mendaftar. Setelah pengajuan disetujui, nomor dan lokasi kios hanya dapat diubah oleh admin pasar.',
            ),
          ],
        'Kebijakan Privasi' => const [
            (
              judul: 'Data yang digunakan',
              isi: 'Aplikasi dapat memproses nama, email, foto profil, informasi kios dan WhatsApp, dokumen verifikasi kios, katalog dan foto buku, pesan chat, unggahan forum, serta token notifikasi.',
            ),
            (
              judul: 'Tujuan penggunaan',
              isi: 'Data digunakan untuk membuat dan mengamankan akun, menampilkan profil serta katalog kios, memproses pengajuan kios, menyediakan chat dan forum, serta mengirim notifikasi yang diminta.',
            ),
            (
              judul: 'Data yang dapat dilihat pengguna lain',
              isi: 'Nama kios, pemilik, nomor WhatsApp, lokasi, status, foto toko, dan katalog dapat tampil di aplikasi. Nama, foto profil, dan unggahan forum dapat terlihat oleh pengguna lain. Pesan chat ditampilkan kepada pihak dalam percakapan dan dapat diproses pengelola untuk menjalankan layanan. Dokumen verifikasi kios digunakan untuk pemeriksaan admin.',
            ),
            (
              judul: 'Penyimpanan dan layanan pihak ketiga',
              isi: 'Data disimpan pada layanan server dan penyimpanan yang mendukung aplikasi. Fitur masuk Google, bila digunakan, melibatkan layanan Google. Data hanya dibagikan sejauh diperlukan untuk menjalankan fitur atau memenuhi kewajiban yang berlaku.',
            ),
            (
              judul: 'Pilihan dan permintaan data',
              isi: 'Anda dapat memperbarui informasi profil yang tersedia di aplikasi. Untuk meminta akses, koreksi, atau penghapusan data, hubungi pengelola Pasar Buku Wilis melalui kanal resmi.',
            ),
            (
              judul: 'Perubahan kebijakan',
              isi: 'Kebijakan ini dapat diperbarui saat fitur atau cara pengelolaan data berubah. Versi terbaru akan ditampilkan pada halaman ini.',
            ),
          ],
        _ => const [],
      };

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.pageSoft,
        appBar: AppBar(
          backgroundColor: AppColors.glassFill,
          surfaceTintColor: Colors.transparent,
          title: Text(judul, style: serif(20)),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainer,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.outlineSoft),
              ),
              child: Text(_pengantar, style: sans(14, color: AppColors.ink, height: 1.55)),
            ),
            const SizedBox(height: 14),
            for (var i = 0; i < _bagian.length; i++) ...[
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.surfaceCard,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppColors.outlineSoft),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_bagian[i].judul, style: sans(15, weight: FontWeight.w800, color: AppColors.primaryDark)),
                  const SizedBox(height: 6),
                  Text(_bagian[i].isi, style: sans(13, color: AppColors.body, height: 1.6)),
                ]),
              ),
              if (i < _bagian.length - 1) const SizedBox(height: 10),
            ],
          ],
        ),
      );
}
