import 'package:flutter/material.dart';

/// 从原 App 的 LFPalette 提取的配色
class LF {
  final bool dark;
  final Color bg, card, card2, line, accent, accentSoft, accentDeep, onAccent;
  final Color textHi, textMid, textLo, good, warn, bad, selectedThumb;
  final Color buttonStart, buttonEnd, buttonText;

  const LF({
    required this.dark,
    required this.bg,
    required this.card,
    required this.card2,
    required this.line,
    required this.accent,
    required this.accentSoft,
    required this.accentDeep,
    required this.onAccent,
    required this.textHi,
    required this.textMid,
    required this.textLo,
    required this.good,
    required this.warn,
    required this.bad,
    required this.selectedThumb,
    required this.buttonStart,
    required this.buttonEnd,
    required this.buttonText,
  });

  static const light = LF(
    dark: false,
    bg: Color(0xFFF5F2EC),
    card: Color(0xFFFFFFFF),
    card2: Color(0xFFEFEAE0),
    line: Color(0xFFDCD5C7),
    accent: Color(0xFFA9711C),
    accentSoft: Color(0xFFF3E4C5),
    accentDeep: Color(0xFF7E4F0E),
    onAccent: Color(0xFFFFFFFF),
    textHi: Color(0xFF1B1915),
    textMid: Color(0xFF686158),
    textLo: Color(0xFF91897C),
    good: Color(0xFF2E7D58),
    warn: Color(0xFFB07B16),
    bad: Color(0xFFC15040),
    selectedThumb: Color(0xFFF7EBD2),
    buttonStart: Color(0xFFC38C2B),
    buttonEnd: Color(0xFF8A5A12),
    buttonText: Color(0xFFFFFFFF),
  );

  static const darkPalette = LF(
    dark: true,
    bg: Color(0xFF0C0C0E),
    card: Color(0xFF15151A),
    card2: Color(0xFF1E1E25),
    line: Color(0xFF2B2B33),
    accent: Color(0xFFE4A238),
    accentSoft: Color(0xFF3A2E14),
    accentDeep: Color(0xFF241A0A),
    onAccent: Color(0xFF1A1206),
    textHi: Color(0xFFF4F2EE),
    textMid: Color(0xFFABA8A2),
    textLo: Color(0xFF6D6A64),
    good: Color(0xFF5FBF8A),
    warn: Color(0xFFE3B04B),
    bad: Color(0xFFDA6152),
    selectedThumb: Color(0xFFE9D4A8),
    buttonStart: Color(0xFFC38C2B),
    buttonEnd: Color(0xFF8A5A12),
    buttonText: Color(0xFFFFFFFF),
  );

  Color tone(String t) => switch (t) {
        'GOOD' => good,
        'WARN' => warn,
        'BAD' => bad,
        _ => textLo,
      };
}

/// 全局主题访问
class AppTheme extends InheritedWidget {
  final LF palette;
  const AppTheme({super.key, required this.palette, required super.child});

  static LF of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppTheme>()?.palette ?? LF.light;

  @override
  bool updateShouldNotify(AppTheme oldWidget) => oldWidget.palette != palette;
}

ThemeData buildTheme(LF p) {
  final scheme = ColorScheme(
    brightness: p.dark ? Brightness.dark : Brightness.light,
    primary: p.accent,
    onPrimary: p.onAccent,
    secondary: p.accentDeep,
    onSecondary: p.onAccent,
    error: p.bad,
    onError: Colors.white,
    surface: p.card,
    onSurface: p.textHi,
  );
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: p.bg,
    fontFamilyFallback: const ['PingFang SC', 'Heiti SC', 'Noto Sans CJK SC'],
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: p.textHi, displayColor: p.textHi),
    dividerColor: p.line,
    cardTheme: CardThemeData(
      color: p.card,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: p.line),
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: p.bg,
      surfaceTintColor: Colors.transparent,
      foregroundColor: p.textHi,
      elevation: 0,
      centerTitle: false,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: p.card2,
      selectedColor: p.accentSoft,
      side: BorderSide(color: p.line),
      labelStyle: TextStyle(color: p.textMid, fontSize: 13),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: p.card,
      indicatorColor: p.accentSoft,
      surfaceTintColor: Colors.transparent,
      labelTextStyle: WidgetStatePropertyAll(TextStyle(fontSize: 11, color: p.textMid)),
    ),
  );
}
