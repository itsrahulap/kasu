import 'package:flutter/material.dart';

const incomeColor = Color(0xFF27A048);
const expenseColor = Color(0xFFE0503E);
const warnColor = Color(0xFFE8890C);

ThemeData appTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final bg = Color(dark ? 0xFF101113 : 0xFFF2F6F9);
  final card = Color(dark ? 0xFF1C1D20 : 0xFFFFFFFF);
  final ink = Color(dark ? 0xFFE5E5E5 : 0xFF1A1C1F);
  final pill = Color(dark ? 0xFF2D3036 : 0xFFE4E9F0);
  final accent = Color(dark ? 0xFF2FBF8F : 0xFF0B6B50);
  final onAccent = Color(dark ? 0xFF04120D : 0xFFFDFDFD);
  final scheme = ColorScheme.fromSeed(seedColor: const Color(0xFF0B6B50), brightness: brightness).copyWith(
    primary: accent,
    onPrimary: onAccent,
    surface: bg,
    onSurface: ink,
    onSurfaceVariant: Color(dark ? 0xFFA9AAAD : 0xFF4C4F54),
    secondaryContainer: pill,
    onSecondaryContainer: ink,
    surfaceContainerHighest: pill,
    outlineVariant: Color(dark ? 0xFF2E3035 : 0xFFE4E8EE),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: bg,
    cardTheme: CardThemeData(color: card, elevation: 0, margin: EdgeInsets.zero, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
    appBarTheme: AppBarTheme(backgroundColor: bg, scrolledUnderElevation: 0, titleTextStyle: TextStyle(fontSize: 20, color: ink)),
    navigationBarTheme: NavigationBarThemeData(backgroundColor: Color(dark ? 0xFF18191C : 0xFFF9FAFE), indicatorColor: pill),
    floatingActionButtonTheme: FloatingActionButtonThemeData(backgroundColor: accent, foregroundColor: onAccent),
    bottomSheetTheme: BottomSheetThemeData(backgroundColor: bg),
  );
}
