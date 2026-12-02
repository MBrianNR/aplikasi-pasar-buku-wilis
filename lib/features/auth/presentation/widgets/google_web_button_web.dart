import 'package:flutter/widgets.dart';
import 'package:google_sign_in_web/web_only.dart' as web;

/// Tombol resmi dari Google Identity Services. Hasil login tidak dikembalikan
/// lewat tombol ini, tetapi lewat `GoogleSignIn.instance.authenticationEvents`.
///
/// Google hanya mengizinkan lebar 200-400px dan tinggi 40px (size large), jadi
/// bentuknya diset pill + outline agar mirip tombol lain di halaman Masuk.
Widget renderGoogleWebButton({double width = 320}) => web.renderButton(
      configuration: web.GSIButtonConfiguration(
        type: web.GSIButtonType.standard,
        theme: web.GSIButtonTheme.outline,
        size: web.GSIButtonSize.large,
        text: web.GSIButtonText.signinWith,
        shape: web.GSIButtonShape.pill,
        logoAlignment: web.GSIButtonLogoAlignment.center,
        minimumWidth: width.clamp(200.0, 400.0),
      ),
    );
