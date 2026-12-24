import 'package:flutter/material.dart';

const _light = ColorScheme(
  brightness: Brightness.light,
  primary: Color(0xFF2B4C8C),
  onPrimary: Color(0xFFFFFFFF),
  primaryContainer: Color(0xFF345696),
  onPrimaryContainer: Color(0xFFFFFFFF),
  inversePrimary: Color(0xFF9CC3FF),
  secondary: Color(0xFF3A6098),
  onSecondary: Color(0xFFFFFFFF),
  secondaryContainer: Color(0xFFE5EAF1),
  onSecondaryContainer: Color(0xFF4A4C51),
  tertiary: Color(0xFF825D68),
  onTertiary: Color(0xFFFFFFFF),
  tertiaryContainer: Color(0xFFF8E3E8),
  onTertiaryContainer: Color(0xFF6A4C55),
  surface: Color(0xFFF3F6F9),
  onSurface: Color(0xFF1A1B1E),
  onSurfaceVariant: Color(0xFF4A4C51),
  surfaceTint: Color(0xFFEEF2F8),
  inverseSurface: Color(0xFF2F3033),
  onInverseSurface: Color(0xFFF2F2F2),
  error: Color(0xFFAE2A27),
  onError: Color(0xFFFFFFFF),
  errorContainer: Color(0xFFFBEBEB),
  onErrorContainer: Color(0xFF8C2522),
  outline: Color(0xFFA6ACB8),
  outlineVariant: Color(0xFFE8EBF2),
  scrim: Color(0xFF000000),
  surfaceBright: Color(0xFFFFFFFF),
  surfaceContainer: Color(0xFFF8FAFD),
  surfaceContainerHigh: Color(0xFFF2F5F9),
  surfaceContainerHighest: Color(0xFFFFFFFF),
  surfaceContainerLow: Color(0xFFFCFDFE),
  surfaceContainerLowest: Color(0xFFF6F6F6),
  surfaceDim: Color(0xFFF5F7FA),
);

const _dark = ColorScheme(
  brightness: Brightness.dark,
  primary: Color(0xFF4D82FF),
  onPrimary: Color(0xFFFFFFFF),
  primaryContainer: Color(0xFF5583EF),
  onPrimaryContainer: Color(0xFFFFFFFF),
  inversePrimary: Color(0xFF1B4494),
  secondary: Color(0xFF69A8E6),
  onSecondary: Color(0xFFE8E8E8),
  secondaryContainer: Color(0xFF26272C),
  onSecondaryContainer: Color(0xFFE5E5E5),
  tertiary: Color(0xFF6B4149),
  onTertiary: Color(0xFFE8E8E8),
  tertiaryContainer: Color(0xFF442A30),
  onTertiaryContainer: Color(0xFFE6BDC3),
  surface: Color(0xFF1A1B1E),
  onSurface: Color(0xFFE5E5E5),
  onSurfaceVariant: Color(0xFFA9AAAD),
  surfaceTint: Color(0xFF4D82FF),
  inverseSurface: Color(0xFFE3E3E3),
  onInverseSurface: Color(0xFF1A1B1E),
  error: Color(0xFFFF6B61),
  onError: Color(0xFF000000),
  errorContainer: Color(0xFF693332),
  onErrorContainer: Color(0xFFFFDAD7),
  outline: Color(0xFF616266),
  outlineVariant: Color(0xFF2B2C30),
  scrim: Color(0xFF000000),
  surfaceBright: Color(0xFF23242A),
  surfaceContainer: Color(0xFF1D1E22),
  surfaceContainerHigh: Color(0xFF26272C),
  surfaceContainerHighest: Color(0xFF26272C),
  surfaceContainerLow: Color(0xFF202124),
  surfaceContainerLowest: Color(0xFF151618),
  surfaceDim: Color(0xFF131415),
);

bool _isDark(BuildContext context) => Theme.of(context).brightness == Brightness.dark;
Color incomeColor(BuildContext context) => Color(_isDark(context) ? 0xFF33D17A : 0xFF0A7023);
Color expenseColor(BuildContext context) => Color(_isDark(context) ? 0xFFEA634B : 0xFFB82626);
Color warnColor(BuildContext context) => Color(_isDark(context) ? 0xFFFFD632 : 0xFFC85520);

const chartColor = Color(0xFF69A8E6);
Color budgetColor(int percent) => Color(switch (percent) { >= 100 => 0xFFE53935, >= 90 => 0xFFF4511E, >= 60 => 0xFFFB8C00, >= 40 => 0xFFFDD835, >= 20 => 0xFF7CB342, _ => 0xFF43A047 });

ThemeData appTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme = dark ? _dark : _light;
  return ThemeData(
    useMaterial3: true,
    tabBarTheme: TabBarThemeData(labelColor: scheme.onSurface, unselectedLabelColor: scheme.onSurfaceVariant, indicatorColor: scheme.onSurface, dividerColor: scheme.outlineVariant),
    navigationBarTheme: NavigationBarThemeData(backgroundColor: scheme.surfaceContainer, indicatorColor: scheme.secondaryContainer),
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    cardTheme: CardThemeData(color: Color(dark ? 0xFF202124 : 0xFFFFFFFF), elevation: 0, margin: EdgeInsets.zero, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
    appBarTheme: AppBarTheme(backgroundColor: scheme.surface, scrolledUnderElevation: 0),
    dialogTheme: DialogThemeData(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))),
    floatingActionButtonTheme: FloatingActionButtonThemeData(backgroundColor: scheme.primaryContainer, foregroundColor: scheme.onPrimaryContainer),
  );
}
