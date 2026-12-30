import 'package:material_ui/material_ui.dart';

abstract class AppColors {
  // ── Primary interactive palette (Mautamu Sweet Pink) ───────────────────────
  static const Color hotPink   = Color(0xFFFF1493); // Vibrant Mautamu Sweet Pink
  static const Color lightPink = Color(0xFFFF69B4); // Sweet Bubblegum Pink
  static const Color deepRose  = Color(0xFFD81B60); // Rich Raspberry Pink

  // Semantic Aliases
  static const Color primary      = hotPink;
  static const Color primaryLight = lightPink;

  // ── Backgrounds & Canvas (Apple Industrial Off-White) ─────────────────────
  static const Color background  = Color(0xFFF5F5F7); // Apple Parchment Canvas
  static const Color cardWhite   = Color(0xFFFFFFFF); // Pure White Surface
  static const Color blushCard   = Color(0xFFFFF0F5); // Subtle Rose Cream Tint (Lavender Blush)
  static const Color surfaceMuted = Color(0xFFEFEFF4); // Apple Grouped Table Inset

  // ── Apple Industrial Neutrals (Typography) ────────────────────────────────
  static const Color ink          = Color(0xFF1D1D1F); // Apple Deep Charcoal (Headings & Primary)
  static const Color inkSecondary = Color(0xFF6E6E73); // Apple Secondary Label
  static const Color inkMuted     = Color(0xFF86868B); // Apple Tertiary / Placeholder
  static const Color inkTertiary  = inkMuted;          // Apple Tertiary Label

  // Legacy Semantic Aliases (Maintains full backward-compatibility)
  static const Color textDark   = ink;
  static const Color textMedium = inkSecondary;
  static const Color textLight  = inkMuted;

  // ── Hairline Borders (Crisp 1px Apple Inset Separators) ───────────────────
  static const Color borderHairline       = Color(0xFFE5E5EA); // Standard iOS Separator
  static const Color borderHairlineSubtle = Color(0xFFF2F2F7); // Ultra-light divider

  // ── Status & Feedback ─────────────────────────────────────────────────────
  static const Color success = Color(0xFF10B981); // Emerald Green
  static const Color warning = Color(0xFFF59E0B); // Amber
  static const Color error   = Color(0xFFEF4444); // Crimson Red
  static const Color offline = Color(0xFF94A3B8); // Slate Grey

  // ── Shadows (Ultra-subtle diffused elevation) ─────────────────────────────
  static const Color cardShadow  = Color(0x08000000); // 3% Black ambient
  static const Color pinkShadow  = Color(0x28FF1493); // Sweet Pink ambient glow

  // ── Category backgrounds (Curated gourmet tints for product card visuals) ──
  static const Color candyBg     = Color(0xFFFCE7F3); // Rose Cream
  static const Color iceCreamBg  = Color(0xFFE0F2FE); // Glacier Sky
  static const Color cakeBg      = Color(0xFFFEF3C7); // Warm Brioche
  static const Color softDrinkBg = Color(0xFFDCFCE7); // Fresh Mint

  // ── Category helpers (Preserved strictly for product cards) ───────────────
  static Color categoryBg(String category) => switch (category) {
    'candy'      => candyBg,
    'ice_cream'  => iceCreamBg,
    'cake'       => cakeBg,
    'soft_drink' => softDrinkBg,
    _            => const Color(0xFFF3F4F6),
  };

  static String categoryEmoji(String category) => switch (category) {
    'candy'      => '🍬',
    'ice_cream'  => '🍦',
    'cake'       => '🎂',
    'soft_drink' => '🥤',
    _            => '🍭',
  };
}
