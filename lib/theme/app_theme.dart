import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class AppColors {
  static const primary = Color(0xFF4F6EF7);
  static const primaryDark = Color(0xFF3A55D6);
  static const primaryLight = Color(0xFFEEF1FF);
  static const ink = Color(0xFF1F2430);
  static const sub = Color(0xFF6B7280);
  static const line = Color(0xFFE7E9F0);
  static const bg = Color(0xFFF4F6FB);
  static const green = Color(0xFF22C08A);
  static const amber = Color(0xFFF5A623);
  static const red = Color(0xFFEF5B6B);
  static const violet = Color(0xFF8B5CF6);
  static const grey = Color(0xFFB8BFCC);
  static const glassSurface = Color(0xCCFFFFFF);
  static const glassBorder = Color(0xB3FFFFFF);

  static const List<Color> palette = [
    primary,
    green,
    amber,
    violet,
    Color(0xFF06B6D4),
    Color(0xFFEC4899),
    Color(0xFF10B981),
    Color(0xFFF97316),
  ];

  static String hexOf(Color c) {
    final s =
        c.value.toRadixString(16).padLeft(8, '0').substring(2).toUpperCase();
    return '#$s';
  }

  static Color fromHex(String hex) {
    final s = hex.replaceAll('#', '').toUpperCase();
    if (s.length == 6) return Color(int.parse('FF$s', radix: 16));
    return Color(int.parse(s.padLeft(8, 'F'), radix: 16));
  }
}

/// A single SF Symbols-inspired icon vocabulary for the entire app.
/// Keeping these aliases in one place makes every surface use the same
/// rounded, lightweight Cupertino visual language.
class AppIcons {
  static const back = CupertinoIcons.chevron_back;
  static const forward = CupertinoIcons.chevron_forward;
  static const close = CupertinoIcons.xmark;
  static const add = CupertinoIcons.plus;
  static const addCircle = CupertinoIcons.plus_circle;
  static const calendar = CupertinoIcons.calendar;
  static const calendarActive = CupertinoIcons.calendar_today;
  static const people = CupertinoIcons.person_2;
  static const peopleActive = CupertinoIcons.person_2_fill;
  static const book = CupertinoIcons.book;
  static const bookActive = CupertinoIcons.book_fill;
  static const settings = CupertinoIcons.settings;
  static const settingsActive = CupertinoIcons.settings_solid;
  static const chart = CupertinoIcons.chart_bar_square;
  static const copy = CupertinoIcons.doc_on_doc;
  static const filter = CupertinoIcons.line_horizontal_3_decrease;
  static const checkCircle = CupertinoIcons.checkmark_circle_fill;
  static const radio = CupertinoIcons.circle;
  static const folder = CupertinoIcons.folder;
  static const edit = CupertinoIcons.pencil_outline;
  static const delete = CupertinoIcons.trash;
  static const search = CupertinoIcons.search;
  static const personAdd = CupertinoIcons.person_add;
  static const personSearch = CupertinoIcons.person_crop_circle;
  static const clock = CupertinoIcons.clock;
  static const event = CupertinoIcons.calendar;
  static const empty = CupertinoIcons.calendar_badge_minus;
  static const upload = CupertinoIcons.square_arrow_up;
  static const backup = CupertinoIcons.archivebox;
  static const cloud = CupertinoIcons.cloud;
  static const notification = CupertinoIcons.bell;
  static const business = CupertinoIcons.building_2_fill;
  static const info = CupertinoIcons.info_circle;
}

class AppTheme {
  static ThemeData light() {
    final base = ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: Colors.transparent,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        primary: AppColors.primary,
        surface: Colors.white,
        error: AppColors.red,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(
          color: AppColors.ink,
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
      dividerTheme:
          const DividerThemeData(color: AppColors.line, space: 1, thickness: 1),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        indicatorColor: AppColors.primaryLight,
        labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
              fontSize: 11,
              fontWeight: states.contains(WidgetState.selected)
                  ? FontWeight.w700
                  : FontWeight.w400,
              color: states.contains(WidgetState.selected)
                  ? AppColors.primary
                  : AppColors.sub,
            )),
        iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
              color: states.contains(WidgetState.selected)
                  ? AppColors.primary
                  : AppColors.sub,
              size: 22,
            )),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xB8FFFFFF),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
        labelStyle: const TextStyle(fontSize: 12.5, color: AppColors.sub),
        hintStyle: const TextStyle(fontSize: 13, color: AppColors.grey),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          textStyle:
              const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.ink,
        contentTextStyle: const TextStyle(fontSize: 13, color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        behavior: SnackBarBehavior.floating,
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: <TargetPlatform, PageTransitionsBuilder>{
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        },
      ),
    );
    return base;
  }
}
