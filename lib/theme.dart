import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Design tokens for FoodFlow, mirrored from the original mockup.
class AppColors {
  AppColors._();

  static const Color primary = Color(0xFFE84C3D); // warm red
  static const Color green = Color(0xFF37A05A); // delivery green
  static const Color amber = Color(0xFFF6B43E);
  static const Color starGold = Color(0xFFF0A21E); // rating stars

  // Surfaces
  static const Color screenBg = Color(0xFFFFF6E9); // cream app background
  static const Color frame = Color(0xFF1F140C); // phone bezel
  static const Color card = Colors.white;
  static const Color peach = Color(0xFFFFE9E2); // pill / chip accent

  // Text
  static const Color textDark = Color(0xFF3A2A1E);
  static const Color textBody = Color(0xFF6A5A48);
  static const Color textSoft = Color(0xFF5A4A38);
  static const Color textMuted = Color(0xFF9B8A72);
  static const Color textFaint = Color(0xFFB9A98F);

  // Lines / fills
  static const Color divider = Color(0xFFF1E7D6);
  static const Color dotIdle = Color(0xFFEBD9C0);

  // Background gradient (radial, warm butter tones)
  static const Color bgTop = Color(0xFFFFEFCF);
  static const Color bgBottom = Color(0xFFFFE2BD);
}

/// Baloo 2 — rounded display font for headings, prices and buttons.
TextStyle baloo({
  double size = 16,
  FontWeight weight = FontWeight.w700,
  Color color = AppColors.textDark,
  double? height,
  double? letterSpacing,
}) {
  return GoogleFonts.baloo2(
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
    letterSpacing: letterSpacing,
  );
}

/// Nunito — body / label font.
TextStyle nunito({
  double size = 14,
  FontWeight weight = FontWeight.w700,
  Color color = AppColors.textBody,
  double? height,
  double? letterSpacing,
}) {
  return GoogleFonts.nunito(
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
    letterSpacing: letterSpacing,
  );
}

/// Soft warm shadow used across cards.
List<BoxShadow> softShadow({
  double blur = 26,
  double y = 12,
  double opacity = 0.08,
}) {
  return [
    BoxShadow(
      color: const Color(0xFF7C500F).withValues(alpha: opacity),
      blurRadius: blur,
      offset: Offset(0, y),
    ),
  ];
}
