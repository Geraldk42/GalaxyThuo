import 'package:material_ui/material_ui.dart';
import '../constants/app_categories.dart';

abstract class AppColors {
  // ── Primary interactive palette (GalaxyThuo Warm Amber & Charcoal) ─────────
  static const Color amber       = Color(0xFFD97706); // Warm Amber Primary
  static const Color amberLight  = Color(0xFFF59E0B); // Rich Gold / Dark Mode Primary
  static const Color burntCopper = Color(0xFFB45309); // Deep Copper Accent

  // Semantic Aliases
  static const Color primary      = amber;
  static const Color primaryLight = amberLight;
  static const Color deepAccent   = burntCopper;

  // Backward-compatible aliases (mapped to Warm Amber palette)
  static const Color hotPink   = amber;
  static const Color lightPink = amberLight;
  static const Color deepRose  = burntCopper;

  // ── Light Mode Backgrounds & Canvas ───────────────────────────────────────
  static const Color background   = Color(0xFFF8F7F4); // Warm Stone Canvas
  static const Color cardWhite    = Color(0xFFFFFFFF); // Pure White Surface
  static const Color accentTint   = Color(0xFFFFFBEB); // Subtle Warm Amber Tint
  static const Color blushCard    = accentTint;        // Backward-compatible alias
  static const Color surfaceMuted = Color(0xFFF1EFEA); // Warm Grouped Inset

  // ── Dark Mode Backgrounds & Canvas (Subtle Zinc-Charcoal) ─────────────────
  static const Color darkBackground      = Color(0xFF18181B); // Soft Charcoal Canvas
  static const Color darkSurface         = Color(0xFF222226); // Subtle Lifted Card
  static const Color darkSurfaceElevated = Color(0xFF2A2A2F); // Soft Input / Grouped Fill
  static const Color darkAccentTint      = Color(0xFF2A241B); // Muted Warm Amber Tint

  // ── Typography Neutrals (Light) ───────────────────────────────────────────
  static const Color ink          = Color(0xFF1C1917); // Warm Deep Charcoal
  static const Color inkSecondary = Color(0xFF57534E); // Warm Stone Secondary
  static const Color inkMuted     = Color(0xFF78716C); // Muted Stone Tertiary
  static const Color inkTertiary  = inkMuted;

  // ── Typography Neutrals (Dark — Soft, Low-Glare Contrast) ─────────────────
  static const Color darkInk          = Color(0xFFE4E4E7); // Soft Off-White
  static const Color darkInkSecondary = Color(0xFFA1A1AA); // Muted Zinc Grey
  static const Color darkInkMuted     = Color(0xFF71717A); // Subtle Placeholder Grey

  // Legacy Semantic Aliases
  static const Color textDark   = ink;
  static const Color textMedium = inkSecondary;
  static const Color textLight  = inkMuted;

  // ── Hairline Borders ──────────────────────────────────────────────────────
  static const Color borderHairline       = Color(0xFFE7E5E4);
  static const Color borderHairlineSubtle = Color(0xFFF5F5F4);
  static const Color darkBorderHairline   = Color(0xFF323238);

  // ── Status & Feedback ─────────────────────────────────────────────────────
  static const Color success = Color(0xFF10B981); // Emerald Green
  static const Color warning = Color(0xFFF59E0B); // Amber
  static const Color error   = Color(0xFFEF4444); // Crimson Red
  static const Color offline = Color(0xFF94A3B8); // Slate Grey

  // ── Shadows ───────────────────────────────────────────────────────────────
  static const Color cardShadow    = Color(0x08000000);
  static const Color primaryShadow = Color(0x28D97706); // Warm Amber ambient glow
  static const Color pinkShadow    = primaryShadow;     // Backward-compatible alias

  // ── Category helpers (delegated to AppCategories single source of truth) ──
  static Color categoryBg(String category, {bool isDark = false}) =>
      AppCategories.bgColorFor(category, isDark: isDark);

  static String categoryEmoji(String category) =>
      AppCategories.emojiFor(category);
}

/// Theme-aware color helpers for clean Light & Dark mode support.
extension AppThemeColors on BuildContext {
  bool get isDarkMode => Theme.of(this).brightness == Brightness.dark;
  Color get scaffoldBg => isDarkMode ? AppColors.darkBackground : AppColors.background;
  Color get cardBg => isDarkMode ? AppColors.darkSurface : AppColors.cardWhite;
  Color get elevatedBg => isDarkMode ? AppColors.darkSurfaceElevated : AppColors.surfaceMuted;
  Color get accentTintBg => isDarkMode ? AppColors.darkAccentTint : AppColors.accentTint;
  Color get inkColor => isDarkMode ? AppColors.darkInk : AppColors.ink;
  Color get inkSecondaryColor => isDarkMode ? AppColors.darkInkSecondary : AppColors.inkSecondary;
  Color get inkMutedColor => isDarkMode ? AppColors.darkInkMuted : AppColors.inkMuted;
  Color get borderColor => isDarkMode ? AppColors.darkBorderHairline : AppColors.borderHairline;
  Color get subtleBorderColor => isDarkMode ? AppColors.darkBorderHairline : AppColors.borderHairlineSubtle;
}
