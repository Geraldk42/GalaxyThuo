import 'package:material_ui/material_ui.dart';

/// Metadata for a single product category in GalaxyThuo POS.
class AppCategoryMeta {
  final String dbValue;
  final String label;
  final String shortLabel;
  final String emoji;
  final Color lightBg;
  final Color darkBg;
  final Color chartColor;

  const AppCategoryMeta({
    required this.dbValue,
    required this.label,
    required this.shortLabel,
    required this.emoji,
    required this.lightBg,
    required this.darkBg,
    required this.chartColor,
  });
}

/// Single source of truth for all bar & restaurant product categories.
abstract class AppCategories {
  static const List<AppCategoryMeta> all = [
    AppCategoryMeta(
      dbValue: 'food',
      label: 'Food',
      shortLabel: 'Food',
      emoji: '🍽️',
      lightBg: Color(0xFFFFEDD5),
      darkBg: Color(0xFF3B2314),
      chartColor: Color(0xFFEA580C),
    ),
    AppCategoryMeta(
      dbValue: 'beer',
      label: 'Beer',
      shortLabel: 'Beer',
      emoji: '🍺',
      lightBg: Color(0xFFFEF3C7),
      darkBg: Color(0xFF382B10),
      chartColor: Color(0xFFD97706),
    ),
    AppCategoryMeta(
      dbValue: 'spirits',
      label: 'Spirits',
      shortLabel: 'Spirits',
      emoji: '🥃',
      lightBg: Color(0xFFFDE68A),
      darkBg: Color(0xFF362612),
      chartColor: Color(0xFFB45309),
    ),
    AppCategoryMeta(
      dbValue: 'wine',
      label: 'Wine',
      shortLabel: 'Wine',
      emoji: '🍷',
      lightBg: Color(0xFFFCE7F3),
      darkBg: Color(0xFF3A1929),
      chartColor: Color(0xFFBE185D),
    ),
    AppCategoryMeta(
      dbValue: 'cocktails',
      label: 'Cocktails',
      shortLabel: 'Cocktails',
      emoji: '🍸',
      lightBg: Color(0xFFCCFBF1),
      darkBg: Color(0xFF13312E),
      chartColor: Color(0xFF0D9488),
    ),
    AppCategoryMeta(
      dbValue: 'soft_drink',
      label: 'Soft Drinks',
      shortLabel: 'Drinks',
      emoji: '🥤',
      lightBg: Color(0xFFDCFCE7),
      darkBg: Color(0xFF143320),
      chartColor: Color(0xFF16A34A),
    ),
  ];

  static const String defaultCategoryDbValue = 'food';
  static const String fallbackEmoji = '🥂';

  static const List<String> productEmojis = [
    '🍽️', '🍔', '🍕', '🥩', '🍗', '🍟', '🥗', '🍲',
    '🍺', '🍻', '🥃', '🍷', '🍸', '🍹', '🍾', '🥤',
  ];

  static final Map<String, AppCategoryMeta> _customMeta = {};

  /// Register custom categories so synchronous helpers (emojiFor, bgColorFor, byDbValue) work everywhere.
  static void registerCustomCategories(Iterable<AppCategoryMeta> custom) {
    _customMeta
      ..clear()
      ..addEntries(custom.map((c) => MapEntry(c.dbValue, c)));
  }

  static List<AppCategoryMeta> get allWithCustom => [...all, ..._customMeta.values];

  static AppCategoryMeta? byDbValue(String dbValue) {
    for (final cat in all) {
      if (cat.dbValue == dbValue) return cat;
    }
    return _customMeta[dbValue];
  }

  static String emojiFor(String dbValue) =>
      byDbValue(dbValue)?.emoji ?? fallbackEmoji;

  static Color bgColorFor(String dbValue, {bool isDark = false}) {
    final cat = byDbValue(dbValue);
    if (cat == null) {
      return isDark ? const Color(0xFF292524) : const Color(0xFFF3F4F6);
    }
    return isDark ? cat.darkBg : cat.lightBg;
  }

  static Map<String, double> emptyCategoryTotals() => {
    for (final cat in all) cat.dbValue: 0,
  };
}
