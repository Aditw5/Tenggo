import 'package:flutter/material.dart';

class AppTheme {
  static const _primary = Color(0xFF315CFF);
  static const _secondary = Color(0xFF8A4DFF);
  static const _success = Color(0xFF0E9F6E);
  static const _warning = Color(0xFFF59E0B);

  static ThemeData get light {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: _primary,
          brightness: Brightness.light,
        ).copyWith(
          primary: _primary,
          secondary: _secondary,
          tertiary: _success,
          error: const Color(0xFFE11D48),
          surface: const Color(0xFFFFFFFF),
        );

    return _theme(scheme, const Color(0xFFF6F7FB));
  }

  static ThemeData get dark {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: _secondary,
          brightness: Brightness.dark,
        ).copyWith(
          primary: const Color(0xFF8EA2FF),
          secondary: const Color(0xFFC4A5FF),
          tertiary: const Color(0xFF5EEAD4),
          surface: const Color(0xFF141821),
        );

    return _theme(scheme, const Color(0xFF0D1117));
  }

  static ThemeData _theme(ColorScheme scheme, Color scaffold) {
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scaffold,
      fontFamily: 'Roboto',
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: scaffold,
        foregroundColor: scheme.onSurface,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.5)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        indicatorColor: scheme.primary.withValues(alpha: 0.12),
        labelTextStyle: WidgetStatePropertyAll(
          TextStyle(fontSize: 12, color: scheme.onSurface),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
      ),
      extensions: const [TenggoColors(success: _success, warning: _warning)],
    );
  }
}

class TenggoColors extends ThemeExtension<TenggoColors> {
  const TenggoColors({required this.success, required this.warning});

  final Color success;
  final Color warning;

  @override
  TenggoColors copyWith({Color? success, Color? warning}) {
    return TenggoColors(
      success: success ?? this.success,
      warning: warning ?? this.warning,
    );
  }

  @override
  TenggoColors lerp(ThemeExtension<TenggoColors>? other, double t) {
    if (other is! TenggoColors) {
      return this;
    }
    return TenggoColors(
      success: Color.lerp(success, other.success, t) ?? success,
      warning: Color.lerp(warning, other.warning, t) ?? warning,
    );
  }
}
