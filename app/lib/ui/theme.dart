import 'package:material_ui/material_ui.dart';

import '../data/song.dart';

class AppColors {
  static const bg = Color(0xFF0D0E12);
  static const surface = Color(0xFF1C1D23);
  static const surfaceHi = Color(0xFF26272E);
  static const text = Color(0xFFF3F1EC);
  static const textDim = Color(0xFFA9A9B2);
  static const textFaint = Color(0xFF8E8E98);
  static const accent = Color(0xFFF2B84B);

  /// Texto de la traducción al inglés (dorado suave).
  static const translation = Color(0xFFE3C27E);
  static const onAccent = Color(0xFF1A1408);
  static const chorusBg = Color(0xFF1A1B21);

  /// Tonos sobrios para las portadas; blanco encima cumple contraste.
  static const covers = [
    Color(0xFF7A3E2E),
    Color(0xFF2E5A7A),
    Color(0xFF4E3E7E),
    Color(0xFF2E6A55),
    Color(0xFF7A5A2E),
    Color(0xFF6A2E5A),
    Color(0xFF3E4E6E),
  ];

  static Color coverFor(Song s) =>
      covers[(s.number * 3 + (s.isEstribillo ? 2 : 0) + s.suffix.length) %
          covers.length];
}

/// Peso para la fuente variable Plus Jakarta Sans.
TextStyle jakarta(
  double size,
  int weight, {
  Color? color,
  double? height,
  double? letterSpacing,
}) => TextStyle(
  fontFamily: 'Jakarta',
  fontSize: size,
  fontWeight: FontWeight.values[((weight ~/ 100) - 1).clamp(0, 8)],
  fontVariations: [FontVariation.weight(weight.toDouble())],
  color: color ?? AppColors.text,
  height: height,
  letterSpacing: letterSpacing,
);

ThemeData buildTheme() {
  final base = ThemeData(
    brightness: Brightness.dark,
    useMaterial3: true,
    fontFamily: 'Jakarta',
    scaffoldBackgroundColor: AppColors.bg,
    colorScheme: const ColorScheme.dark(
      primary: AppColors.accent,
      onPrimary: AppColors.onAccent,
      surface: AppColors.bg,
      onSurface: AppColors.text,
    ),
    splashFactory: InkSparkle.splashFactory,
  );
  return base.copyWith(
    sliderTheme: const SliderThemeData(
      trackHeight: 4,
      activeTrackColor: AppColors.text,
      inactiveTrackColor: Color(0x40FFFFFF),
      thumbColor: AppColors.text,
      overlayShape: RoundSliderOverlayShape(overlayRadius: 16),
      thumbShape: RoundSliderThumbShape(enabledThumbRadius: 6),
    ),
  );
}
