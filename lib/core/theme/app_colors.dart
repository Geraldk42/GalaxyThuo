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

  // ── Dark Mode Backgrounds & Canvas ────────────────────────────────────────
  static const Color darkBackground      = Color(0xFF121212); // Deep Charcoal Canvas
  static const Color darkSurface         = Color(0xFF1C1917); // Warm Charcoal Card
  static const Color darkSurfaceElevated = Color(0xFF292524); // Elevated Bar Surface
  static const Color darkAccentTint      = Color(0xFF2D2212); // Warm Amber Dark Tint

  // ── Typography Neutrals (Light) ───────────────────────────────────────────
  static const Color ink          = Color(0xFF1C1917); // Warm Deep Charcoal
  static const Color inkSecondary = Color(0xFF57534E); // Warm Stone Secondary
  static const Color inkMuted     = Color(0xFF78716C); // Muted Stone Tertiary
  static const Color inkTertiary  = inkMuted;

  // ── Typography Neutrals (Dark) ────────────────────────────────────────────
  static const Color darkInk          = Color(0xFFF5F5F4); // Warm Off-White
  static const Color darkInkSecondary = Color(0xFFA8A29E); // Warm Stone Grey
  static const Color darkInkMuted     = Color(0xFF78716C);

  // Legacy Semantic Aliases
  static const Color textDark   = ink;
  static const Color textMedium = inkSecondary;
  static const Color textLight  = inkMuted;

  // ── Hairline Borders ──────────────────────────────────────────────────────
  static const Color borderHairline       = Color(0xFFE7E5E4);
  static const Color borderHairlineSubtle = Color(0xFFF5F5F4);
  static const Color darkBorderHairline   = Color(0xFF292524);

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
