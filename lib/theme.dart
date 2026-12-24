import 'package:material_ui/material_ui.dart';

abstract final class C {
  static const ink = Color(0xFF1B2A4A);
  static const lapis = Color(0xFF1F3F77);
  static const sand = Color(0xFFEBCF97);
  static const paper = Color(0xFFF9EBC8);
  static const cream = Color(0xFFFFF6DC);
  static const sun = Color(0xFFF0B24A);
  static const clay = Color(0xFF8C431F);

  static const night = Color(0xFF14284B);
  static const deep = Color(0xFF0D1A33);
  static const moon = Color(0xFFF7E6BF);
  static const gold = Color(0xFFD9A441);
  static const red = Color(0xFFA23A26);
  static const redLine = Color(0xFFD07A62);
  static const blue = Color(0xFF2A639F);
  static const blueLine = Color(0xFF6FA3DA);
}

const display = TextStyle(
  fontFamily: 'Marcellus',
  fontWeight: FontWeight.w400,
  height: 1.1,
);
const strong = TextStyle(fontWeight: FontWeight.w800);

ThemeData buildTheme({required bool night}) {
  final fg = night ? C.moon : C.ink;
  final bg = night ? C.night : C.sand;
  final action = night ? C.gold : C.lapis;
  final onAction = night ? C.night : C.cream;
  final base = ThemeData(
    brightness: night ? Brightness.dark : Brightness.light,
    fontFamily: 'AlegreyaSans',
    scaffoldBackgroundColor: bg,
    colorScheme:
        ColorScheme.fromSeed(
          seedColor: C.lapis,
          brightness: night ? Brightness.dark : Brightness.light,
        ).copyWith(
          primary: action,
          onPrimary: onAction,
          surface: night ? C.night : C.paper,
          onSurface: fg,
        ),
  );
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(4));
  const label = TextStyle(
    fontFamily: 'AlegreyaSans',
    fontWeight: FontWeight.w800,
    fontSize: 19,
  );
  return base.copyWith(
    textTheme: base.textTheme
        .apply(bodyColor: fg, displayColor: fg)
        .copyWith(
          bodyMedium: base.textTheme.bodyMedium!.copyWith(
            fontSize: 17,
            height: 1.25,
            fontWeight: FontWeight.w500,
            color: fg,
          ),
        ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: action,
        foregroundColor: onAction,
        minimumSize: const Size(64, 54),
        shape: shape,
        textStyle: label,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: fg,
        minimumSize: const Size(64, 50),
        shape: shape,
        side: BorderSide(color: action, width: 2),
        textStyle: label.copyWith(fontSize: 17),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: fg,
        minimumSize: const Size(48, 48),
        textStyle: label.copyWith(fontSize: 17),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: night ? C.deep : C.paper,
      shape: shape,
      titleTextStyle: display.copyWith(fontSize: 26, color: fg),
      contentTextStyle: TextStyle(
        fontFamily: 'AlegreyaSans',
        fontSize: 18,
        fontWeight: FontWeight.w500,
        color: fg,
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: night ? C.deep : C.paper,
      shape: shape,
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(4)),
      labelStyle: TextStyle(color: fg),
    ),
  );
}
