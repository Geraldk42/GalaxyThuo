import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

class AppTheme {
  static ThemeData get light => ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.hotPink,
      primary: AppColors.hotPink,
      secondary: AppColors.lightPink,
      surface: AppColors.cardWhite,
      onPrimary: Colors.white,
    ),
    scaffoldBackgroundColor: AppColors.background,
    textTheme: GoogleFonts.interTextTheme().copyWith(
      headlineLarge:  GoogleFonts.inter(color: AppColors.ink, fontSize: 28, fontWeight: FontWeight.w700, letterSpacing: -0.6),
      headlineMedium: GoogleFonts.inter(color: AppColors.ink, fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: -0.4),
      titleLarge:     GoogleFonts.inter(color: AppColors.ink, fontSize: 18, fontWeight: FontWeight.w700, letterSpacing: -0.3),
      titleMedium:    GoogleFonts.inter(color: AppColors.ink, fontSize: 15, fontWeight: FontWeight.w600),
      bodyLarge:      GoogleFonts.inter(color: AppColors.ink, fontSize: 15, fontWeight: FontWeight.w400),
      bodyMedium:     GoogleFonts.inter(color: AppColors.inkSecondary, fontSize: 13, fontWeight: FontWeight.w400),
      bodySmall:      GoogleFonts.inter(color: AppColors.inkMuted, fontSize: 12, fontWeight: FontWeight.w400),
      labelLarge:     GoogleFonts.inter(color: AppColors.ink, fontSize: 14, fontWeight: FontWeight.w600),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.background,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: GoogleFonts.inter(
        color: AppColors.ink,
        fontSize: 18,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
      ),
      iconTheme: const IconThemeData(color: AppColors.ink),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.cardWhite,
      elevation: 0,
      indicatorColor: AppColors.hotPink.withValues(alpha: 0.12),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return GoogleFonts.inter(
          fontSize: 11,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          color: selected ? AppColors.hotPink : AppColors.inkSecondary,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(
          color: selected ? AppColors.hotPink : AppColors.inkSecondary,
          size: 22,
        );
      }),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.hotPink,
        foregroundColor: Colors.white,
        minimumSize: const Size(64, 46),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w600),
        elevation: 0,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.cardWhite,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.borderHairline, width: 1),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.borderHairline, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.hotPink, width: 1.5),
      ),
      hintStyle: GoogleFonts.inter(color: AppColors.inkMuted, fontSize: 14),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.cardWhite,
      selectedColor: AppColors.hotPink,
      labelStyle: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500),
      side: const BorderSide(color: AppColors.borderHairline, width: 1),
      shape: const StadiumBorder(),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    ),
    cardTheme: CardThemeData(
      color: AppColors.cardWhite,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.borderHairline, width: 1),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
    ),
  );
}
