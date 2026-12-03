import 'package:presby_hymns/data/database/app_database.dart';

/// Dedicated search normalization and matching for Westminster Shorter Catechism.
class CatechismSearchHelper {
  CatechismSearchHelper._();

  static final RegExp _questionNumberRegex = RegExp(
    r'^(?:[qt]\.?\s*)?(\d+)\.?$',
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

  /// Extracts a question number if [trimmedQuery] is a numeric or `Q`-prefixed
  /// reference (e.g., `1`, `Q1`, `q1`, `Q. 1`, `Q.1`, `1.`), else null.
  static int? extractQuestionNumber(String trimmedQuery) {
    final match = _questionNumberRegex.firstMatch(trimmedQuery);
    if (match == null) return null;
    return int.tryParse(match.group(1)!);
  }

  /// Returns true when [question] matches [rawQuery] by question number,
  /// question text, or answer text (trimmed, case-insensitive, curly-apostrophe safe).
  static bool matchesQuestion(CatechismQuestion question, String rawQuery) {
    final trimmed = rawQuery.trim();
    if (trimmed.isEmpty) return true;

    final targetNumber = extractQuestionNumber(trimmed);
    if (targetNumber != null) {
      return question.number == targetNumber;
    }

    final normalizedQuery = normalizeText(trimmed);
    return normalizeText(question.question).contains(normalizedQuery) ||
        normalizeText(question.answer).contains(normalizedQuery);
  }
}
