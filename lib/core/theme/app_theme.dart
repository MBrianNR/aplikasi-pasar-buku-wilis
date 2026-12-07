import 'package:flutter/material.dart';
import 'app_colors.dart';

const String kSerif = 'PlayfairDisplay';
const String kSans = 'PlusJakartaSans';

/// Gaya teks serif (judul) dan sans (isi) yang selaras dengan proporsi Android 17.
TextStyle serif(
  double size, {
  FontWeight weight = FontWeight.w700,
  Color color = AppColors.ink,
  FontStyle style = FontStyle.normal,
  double? height,
  double? letterSpacing,
}) =>
    TextStyle(
      fontFamily: kSerif,
      fontSize: size,
      fontWeight: weight,
      fontStyle: style,
      color: color,
      height: height,
      letterSpacing: letterSpacing ?? (size >= 22 ? -0.35 : -0.15),
    );

TextStyle sans(
  double size, {
  FontWeight weight = FontWeight.w400,
  Color color = AppColors.body,
  double? height,
  double? letterSpacing,
}) =>
    TextStyle(
      fontFamily: kSans,
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
    );

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    primary: AppColors.primary,
    secondary: AppColors.primaryDark,
    surface: AppColors.pageSoft,
  ).copyWith(
    surface: AppColors.pageSoft,
    surfaceContainerLowest: AppColors.surfaceCard,
    surfaceContainerLow: AppColors.surfaceLow,
    surfaceContainer: AppColors.surfaceContainer,
    surfaceContainerHigh: AppColors.surfaceContainerHigh,
    outlineVariant: AppColors.outlineSoft,
  );

  return ThemeData(
    useMaterial3: true,
    fontFamily: kSans,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.pageSoft,
    dividerColor: AppColors.outlineSoft,
    splashFactory: InkSparkle.splashFactory,
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
      },
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.glassFill,
      foregroundColor: AppColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: serif(20),
    ),
    cardTheme: CardThemeData(
      color: AppColors.surfaceCard,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: AppColors.outlineSoft),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        shape: const StadiumBorder(),
        textStyle: sans(14.5, weight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary,
        backgroundColor: AppColors.surfaceLow,
        side: const BorderSide(color: AppColors.outlineSoft, width: 1.2),
        shape: const StadiumBorder(),
        textStyle: sans(14, weight: FontWeight.w700),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.surfaceLow,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.primary,
      contentTextStyle: sans(13.5, weight: FontWeight.w700, color: Colors.white),
      shape: const StadiumBorder(),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.surfaceLow,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
        side: const BorderSide(color: AppColors.glassStroke, width: 1.2),
      ),
      titleTextStyle: serif(20),
      contentTextStyle: sans(13.5, color: AppColors.body, height: 1.45),
    ),
  );
}
