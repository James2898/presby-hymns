class ParsedConfessionSection {
  final int sectionNumber;
  final String body;
  final String scriptureProofs;

  const ParsedConfessionSection({
    required this.sectionNumber,
    required this.body,
    required this.scriptureProofs,
  });
}

class ParsedConfessionChapter {
  final String language;
  final int chapterNumber;
  final String title;
  final List<ParsedConfessionSection> sections;

  const ParsedConfessionChapter({
    required this.language,
    required this.chapterNumber,
    required this.title,
    required this.sections,
  });
}

class ConfessionValidationIssue {
  final int? chapterNumber;
  final int? sectionNumber;
  final String message;

  const ConfessionValidationIssue({
    this.chapterNumber,
    this.sectionNumber,
    required this.message,
  });

  @override
  String toString() {
    if (chapterNumber != null && sectionNumber != null) {
      return 'Chapter $chapterNumber §$sectionNumber: $message';
    }
    if (chapterNumber != null) {
      return 'Chapter $chapterNumber: $message';
    }
    return message;
  }
}

enum _ConfessionParseField { none, body, proofs }

class ConfessionParser {
  ConfessionParser._();

  static final RegExp _chapterRegex = RegExp(
    r'^##\s+Chapter\s+(\d+)\.\s*(.*)$',
  );
  static final RegExp _sectionRegex = RegExp(r'^###\s+([IVXLCDM]+)\s*$');
  static final RegExp _proofHeaderRegex = RegExp(
    r'^\*\*Scripture Proofs:\*\*\s*$',
    caseSensitive: false,
  );
  static final RegExp _proofLineRegex = RegExp(r'^-\s+([a-z])\.\s*(.+)$');
  static final RegExp _internalSpaceRegex = RegExp(r'[ \t]+');

  static const _romanValues = <String, int>{
    'I': 1,
    'V': 5,
    'X': 10,
    'L': 50,
    'C': 100,
    'D': 500,
    'M': 1000,
  };

  /// Converts a positive integer (1..3999) to uppercase Roman numerals.
  static String intToRoman(int number) {
    if (number <= 0 || number > 3999) {
      throw RangeError.range(number, 1, 3999, 'number');
    }
    const table = <(int, String)>[
      (1000, 'M'),
      (900, 'CM'),
      (500, 'D'),
      (400, 'CD'),
      (100, 'C'),
      (90, 'XC'),
      (50, 'L'),
      (40, 'XL'),
      (10, 'X'),
      (9, 'IX'),
      (5, 'V'),
      (4, 'IV'),
      (1, 'I'),
    ];
    final buf = StringBuffer();
    var remaining = number;
    for (final (value, numeral) in table) {
      while (remaining >= value) {
        buf.write(numeral);
        remaining -= value;
      }
    }
    return buf.toString();
  }

  /// Parses a canonical Roman numeral string (case-insensitive) to an integer,
  /// returning `null` if invalid or non-canonical (e.g. `IIII`, `VV`, `ABC`).
  static int? romanToInt(String input) {
    final upper = input.trim().toUpperCase();
    if (upper.isEmpty) return null;
    var total = 0;
    for (var i = 0; i < upper.length; i++) {
      final curr = _romanValues[upper[i]];
      if (curr == null) return null;
      final next = i + 1 < upper.length ? _romanValues[upper[i + 1]] : null;
      if (next != null && curr < next) {
        total -= curr;
      } else {
        total += curr;
      }
    }
    if (total <= 0 || total > 3999) return null;
    if (intToRoman(total) != upper) return null;
    return total;
  }

  static String _cleanLine(String rawLine) {
    final trimmed = rawLine.trim();
    if (trimmed.isEmpty) return '';
    return trimmed.replaceAll(_internalSpaceRegex, ' ');
  }

  /// Parses raw Westminster Confession of Faith Markdown into ordered chapters
  /// and sections, preserving inline superscript markers (`^[a]`) and
  /// Chapter I §II Canon sub-blocks (`#### Of the Old Testament` / `#### Of the New Testament`).
  static List<ParsedConfessionChapter> parse(
    String rawContent, {
    String language = 'EN',
  }) {
    var normalized = rawContent;
    if (normalized.startsWith('\uFEFF')) {
      normalized = normalized.substring(1);
    }
    normalized = normalized.replaceAll('\r\n', '\n').replaceAll('\r', '\n');

    final chapters = <ParsedConfessionChapter>[];

    int? currentChapterNumber;
    String currentChapterTitle = '';
    var currentSections = <ParsedConfessionSection>[];

    int? currentSectionNumber;
    final bodyLines = <String>[];
    final proofLines = <String>[];
    var currentField = _ConfessionParseField.none;

    void flushSection() {
      if (currentSectionNumber == null) return;
      // Preserve intentional paragraph breaks / #### headings while trimming
      // leading/trailing blank lines.
      while (bodyLines.isNotEmpty && bodyLines.first.isEmpty) {
        bodyLines.removeAt(0);
      }
      while (bodyLines.isNotEmpty && bodyLines.last.isEmpty) {
        bodyLines.removeLast();
      }
      final bodyText = bodyLines.join('\n').trim();
      final proofsText = proofLines.join('\n').trim();

      currentSections.add(
        ParsedConfessionSection(
          sectionNumber: currentSectionNumber!,
          body: bodyText,
          scriptureProofs: proofsText,
        ),
      );

      currentSectionNumber = null;
      bodyLines.clear();
      proofLines.clear();
      currentField = _ConfessionParseField.none;
    }

    void flushChapter() {
      flushSection();
      if (currentChapterNumber == null) return;
      chapters.add(
        ParsedConfessionChapter(
          language: language,
          chapterNumber: currentChapterNumber!,
          title: currentChapterTitle,
          sections: List<ParsedConfessionSection>.unmodifiable(currentSections),
        ),
      );
      currentChapterNumber = null;
      currentChapterTitle = '';
      currentSections = <ParsedConfessionSection>[];
    }

    for (final rawLine in normalized.split('\n')) {
      final line = _cleanLine(rawLine);

      final chapterMatch = _chapterRegex.firstMatch(line);
      if (chapterMatch != null) {
        flushChapter();
        currentChapterNumber = int.parse(chapterMatch.group(1)!);
        currentChapterTitle = chapterMatch.group(2)!.trim();
        continue;
      }

      if (currentChapterNumber == null) continue;

      final sectionMatch = _sectionRegex.firstMatch(line);
      if (sectionMatch != null) {
        final secNum = romanToInt(sectionMatch.group(1)!);
        if (secNum != null) {
          flushSection();
          currentSectionNumber = secNum;
          currentField = _ConfessionParseField.body;
          continue;
        }
      }

      if (currentSectionNumber == null) continue;

      if (_proofHeaderRegex.hasMatch(line)) {
        currentField = _ConfessionParseField.proofs;
        continue;
      }

      if (currentField == _ConfessionParseField.body) {
        if (line.isEmpty) {
          if (bodyLines.isNotEmpty && bodyLines.last.isNotEmpty) {
            bodyLines.add('');
          }
        } else {
          bodyLines.add(line);
        }
      } else if (currentField == _ConfessionParseField.proofs) {
        if (line.isEmpty) continue;
        final proofMatch = _proofLineRegex.firstMatch(line);
        if (proofMatch != null) {
          proofLines.add(
            '${proofMatch.group(1)}. ${proofMatch.group(2)!.trim()}',
          );
        } else if (proofLines.isNotEmpty) {
          proofLines[proofLines.length - 1] = '${proofLines.last} $line';
        }
      }
    }

    flushChapter();
    return chapters;
  }

  /// Strictly validates parsed chapters and sections for chapter count,
  /// contiguous chapter numbering (1..N), contiguous per-chapter section
  /// numbering (1..M), and non-empty titles, bodies, and scripture proofs.
  static List<ConfessionValidationIssue> validate(
    List<ParsedConfessionChapter> chapters, {
    int? expectedChapterCount,
  }) {
    final issues = <ConfessionValidationIssue>[];

    if (chapters.isEmpty) {
      issues.add(
        const ConfessionValidationIssue(
          message: 'Parsed 0 confession chapters.',
        ),
      );
      return issues;
    }

    if (expectedChapterCount != null &&
        chapters.length != expectedChapterCount) {
      issues.add(
        ConfessionValidationIssue(
          message:
              'Expected $expectedChapterCount confession chapters, found ${chapters.length}.',
        ),
      );
    }

    final seenChapterKeys = <String>{};
    var chapterOrderIssueReported = false;

    for (var i = 0; i < chapters.length; i++) {
      final chapter = chapters[i];
      final expectedChapterNumber = i + 1;
      final chapterKey = '${chapter.language}:${chapter.chapterNumber}';

      if (!seenChapterKeys.add(chapterKey)) {
        issues.add(
          ConfessionValidationIssue(
            chapterNumber: chapter.chapterNumber,
            message:
                'Duplicate (language, chapterNumber) entry: ($chapterKey).',
          ),
        );
      }

      if (!chapterOrderIssueReported &&
          chapter.chapterNumber != expectedChapterNumber) {
        chapterOrderIssueReported = true;
        issues.add(
          ConfessionValidationIssue(
            chapterNumber: chapter.chapterNumber,
            message:
                'Non-contiguous or out-of-order chapter numbering: expected Chapter $expectedChapterNumber at position ${i + 1}, found Chapter ${chapter.chapterNumber}.',
          ),
        );
      }

      if (chapter.title.trim().isEmpty) {
        issues.add(
          ConfessionValidationIssue(
            chapterNumber: chapter.chapterNumber,
            message: 'Chapter title is empty.',
          ),
        );
      }

      if (chapter.sections.isEmpty) {
        issues.add(
          ConfessionValidationIssue(
            chapterNumber: chapter.chapterNumber,
            message: 'Chapter has 0 sections.',
          ),
        );
        continue;
      }

      final seenSectionNumbers = <int>{};
      var sectionOrderIssueReported = false;

      for (var sIdx = 0; sIdx < chapter.sections.length; sIdx++) {
        final section = chapter.sections[sIdx];
        final expectedSectionNumber = sIdx + 1;

        if (!seenSectionNumbers.add(section.sectionNumber)) {
          issues.add(
            ConfessionValidationIssue(
              chapterNumber: chapter.chapterNumber,
              sectionNumber: section.sectionNumber,
              message: 'Duplicate section number ${section.sectionNumber}.',
            ),
          );
        }

        if (!sectionOrderIssueReported &&
            section.sectionNumber != expectedSectionNumber) {
          sectionOrderIssueReported = true;
          issues.add(
            ConfessionValidationIssue(
              chapterNumber: chapter.chapterNumber,
              sectionNumber: section.sectionNumber,
              message:
                  'Non-contiguous or out-of-order section numbering: expected section $expectedSectionNumber at position ${sIdx + 1}, found section ${section.sectionNumber}.',
            ),
          );
        }

        if (section.body.trim().isEmpty) {
          issues.add(
            ConfessionValidationIssue(
              chapterNumber: chapter.chapterNumber,
              sectionNumber: section.sectionNumber,
              message: 'Section body is empty.',
            ),
          );
        }

        if (section.scriptureProofs.trim().isEmpty) {
          issues.add(
            ConfessionValidationIssue(
              chapterNumber: chapter.chapterNumber,
              sectionNumber: section.sectionNumber,
              message: 'Scripture proofs are missing or empty.',
            ),
          );
        }
      }
    }

    return issues;
  }
}
