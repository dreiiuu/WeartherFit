// WeartherFit – text styles (same as the Figma text styles).
// Font: Plus Jakarta Sans via google_fonts.
import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

class AppText {
  AppText._();

  static TextStyle _s(double size, FontWeight weight, double lineHeight,
          [Color color = AppColors.textPrimary]) =>
      GoogleFonts.plusJakartaSans(
        fontSize: size,
        fontWeight: weight,
        height: lineHeight / size,
        color: color,
      );

  static TextStyle get display => _s(28, FontWeight.w700, 36);
  static TextStyle get title => _s(20, FontWeight.w700, 28);
  static TextStyle get subtitle => _s(16, FontWeight.w600, 24);
  static TextStyle get body => _s(16, FontWeight.w400, 24);
  static TextStyle get bodyMuted => _s(16, FontWeight.w400, 24, AppColors.textSecondary);
  static TextStyle get label => _s(14, FontWeight.w600, 20);
  static TextStyle get labelMuted => _s(14, FontWeight.w600, 20, AppColors.textSecondary);
  static TextStyle get caption => _s(12, FontWeight.w500, 16);
  static TextStyle get captionMuted => _s(12, FontWeight.w500, 16, AppColors.textSecondary);
}
