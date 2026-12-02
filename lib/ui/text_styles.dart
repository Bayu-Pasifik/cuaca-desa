import 'package:material_ui/material_ui.dart';

/// Tipografi dari STYLE.md. Teks selalu putih (latar gelap/berwarna).
class AppText {
  AppText._();

  static const _white = Color(0xFFFFFFFF);
  static const secondaryColor = Color(0xD9FFFFFF); // putih 85% (kontras >= 4.5:1, lihat theme_test)

  static const hugeTemp = TextStyle(
    fontFamily: 'Poppins',
    fontWeight: FontWeight.w300,
    fontSize: 96,
    height: 1.0,
    color: _white,
  );

  static const title = TextStyle(
    fontFamily: 'Poppins',
    fontWeight: FontWeight.w600,
    fontSize: 22,
    color: _white,
  );

  static const sectionTitle = TextStyle(
    fontFamily: 'Poppins',
    fontWeight: FontWeight.w600,
    fontSize: 12,
    color: secondaryColor,
    letterSpacing: 0.4,
  );

  static const body = TextStyle(
    fontFamily: 'Inter',
    fontWeight: FontWeight.w400,
    fontSize: 15,
    color: _white,
  );

  static const bodyMedium = TextStyle(
    fontFamily: 'Inter',
    fontWeight: FontWeight.w500,
    fontSize: 15,
    color: _white,
  );

  static const secondary = TextStyle(
    fontFamily: 'Inter',
    fontWeight: FontWeight.w400,
    fontSize: 14,
    color: secondaryColor,
  );

  /// Angka kecil (jam, persen) dengan angka tabular.
  static const number = TextStyle(
    fontFamily: 'Inter',
    fontWeight: FontWeight.w500,
    fontSize: 14,
    color: _white,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static const numberSecondary = TextStyle(
    fontFamily: 'Inter',
    fontWeight: FontWeight.w500,
    fontSize: 12,
    color: secondaryColor,
    fontFeatures: [FontFeature.tabularFigures()],
  );
}
