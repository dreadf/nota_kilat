import 'package:flutter/material.dart';

class MaterialTheme {
  const MaterialTheme(this.textTheme);

  final TextTheme textTheme;

  ThemeData light() {
    const primary = Color(0xFF176B5B);

    final colors = ColorScheme.fromSeed(
      seedColor: primary,
      primary: primary,
      surface: const Color(0xFFF8FAF9),
      surfaceContainer: Colors.white,
      onSurface: const Color(0xFF20342F),
      onSurfaceVariant: const Color(0xFF899691),
      secondaryContainer: const Color(0xFFE7F3EF),
      onSecondaryContainer: primary,
      tertiaryContainer: const Color(0xFFFFF4D9),
      onTertiaryContainer: const Color(0xFF9A6500),
      outline: const Color(0xFFE3E9E7),
      error: const Color(0xFFD64545),
      errorContainer: const Color(0xFFFFF0EF),
      onErrorContainer: const Color(0xFFC8423A),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colors,
      scaffoldBackgroundColor: colors.surface,
      textTheme: textTheme
          .copyWith(
            labelSmall: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              height: 1.5,
              letterSpacing: 0,
            ),
          )
          .apply(fontFamily: 'Plus Jakarta Sans'),
      appBarTheme: AppBarTheme(
        backgroundColor: colors.surface,
        foregroundColor: colors.onSurface,
        centerTitle: false,
      ),
      inputDecorationTheme: const InputDecorationThemeData(
        hintStyle: TextStyle(
          fontSize: 13,
          color: Color(0xFFB4BDBA),
        ),
        prefixIconColor: Color(0xFF7B8985),
      ),
    );
  }
}