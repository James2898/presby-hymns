import 'package:presby_hymns/core/confession/confession_parser.dart';

import '../models/confession_models.dart';

/// Dedicated search normalization and matching for Westminster Confession of Faith.
class ConfessionSearchHelper {
  ConfessionSearchHelper._();

  static final RegExp _arabicChapterRegex = RegExp(
    r'^(?:ch(?:apter)?\.?\s*)?(\d+)\.?$',
    caseSensitive: false,
  );

  static final RegExp _romanChapterRegex = RegExp(
    r'^(?:ch(?:apter)?\.?\s*)?([ivxlcdm]+)\.?$',
    caseSensitive: false,
  );

  /// Normalizes typographic curly apostrophes to ASCII apostrophes and lowercases.
  static String normalizeText(String input) {
    return input
        .replaceAll('\u2019', "'")
        .replaceAll('\u2018', "'")
        .trim()
        .toLowerCase();
  }

  /// Extracts a chapter number from Arabic (`1`, `33`, `Ch 1`, `Ch. 1`, `Chapter 1`)
  /// or valid Roman numerals (`I`, `IV`, `XXXIII`, `Ch IV`, `Chapter IV`).
  /// Returns `null` on invalid Roman strings so callers fall back to plain text search.
  static int? extractChapterNumber(String trimmedQuery) {
    final arabicMatch = _arabicChapterRegex.firstMatch(trimmedQuery);
    if (arabicMatch != null) {
      return int.tryParse(arabicMatch.group(1)!);
    }

    final romanMatch = _romanChapterRegex.firstMatch(trimmedQuery);
    if (romanMatch != null) {
      return ConfessionParser.romanToInt(romanMatch.group(1)!);
    }

    return null;
  }

  /// Returns true when [item] matches [rawQuery] by Arabic/Roman chapter number,
  /// chapter title, or section body text (trimmed, case-insensitive, curly-apostrophe safe).
  static bool matchesChapter(
    ConfessionChapterWithSections item,
    String rawQuery,
  ) {
    final trimmed = rawQuery.trim();
    if (trimmed.isEmpty) return true;

    final targetNumber = extractChapterNumber(trimmed);
    if (targetNumber != null) {
      return item.chapter.chapterNumber == targetNumber;
    }

    final normalizedQuery = normalizeText(trimmed);
    return normalizeText(item.chapter.title).contains(normalizedQuery) ||
        normalizeText(item.searchableBody).contains(normalizedQuery);
  }
}
