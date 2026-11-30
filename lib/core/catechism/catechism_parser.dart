class ParsedCatechismQuestion {
  final String language;
  final int number;
  final String question;
  final String answer;
  final String scriptureProofs;

  const ParsedCatechismQuestion({
    required this.language,
    required this.number,
    required this.question,
    required this.answer,
    required this.scriptureProofs,
  });
}

class CatechismValidationIssue {
  final int? questionNumber;
  final String message;

  const CatechismValidationIssue({this.questionNumber, required this.message});

  @override
  String toString() {
    final prefix = questionNumber != null ? 'Question #$questionNumber: ' : '';
    return '$prefix$message';
  }
}

enum _ParseField { none, question, answer, proofs }

class CatechismParser {
  CatechismParser._();

  static final RegExp _questionRegex = RegExp(r'^Q\.\s*(\d+)\.\s*(.*)$');
  static final RegExp _answerRegex = RegExp(r'^A\.\s*(.*)$');
  static final RegExp _internalSpaceRegex = RegExp(r'[ \t]+');

  static String _cleanLine(String rawLine) {
    final trimmed = rawLine.trim();
    if (trimmed.isEmpty) return '';
    return trimmed.replaceAll(_internalSpaceRegex, ' ');
  }

  /// Parses raw Westminster Shorter Catechism Markdown into ordered Q/A/Proofs.
  static List<ParsedCatechismQuestion> parse(
    String rawContent, {
    String language = 'EN',
  }) {
    var normalized = rawContent;
    if (normalized.startsWith('\uFEFF')) {
      normalized = normalized.substring(1);
    }
    normalized = normalized.replaceAll('\r\n', '\n').replaceAll('\r', '\n');

    final results = <ParsedCatechismQuestion>[];

    int? currentNumber;
    final questionLines = <String>[];
    final answerLines = <String>[];
    final proofLines = <String>[];
    var currentField = _ParseField.none;

    void flushCurrent() {
      if (currentNumber == null) return;

      final questionText = questionLines.join(' ').trim();
      final answerText = answerLines.join(' ').trim();
      var proofsText = proofLines.join(' ').trim();
      if (proofsText.startsWith('(') && proofsText.endsWith(')')) {
        proofsText = proofsText.substring(1, proofsText.length - 1).trim();
      }

      results.add(
        ParsedCatechismQuestion(
          language: language,
          number: currentNumber!,
          question: questionText,
          answer: answerText,
          scriptureProofs: proofsText,
        ),
      );

      currentNumber = null;
      questionLines.clear();
      answerLines.clear();
      proofLines.clear();
      currentField = _ParseField.none;
    }

    for (final rawLine in normalized.split('\n')) {
      final line = _cleanLine(rawLine);
      if (line.isEmpty) continue;

      final qMatch = _questionRegex.firstMatch(line);
      if (qMatch != null) {
        flushCurrent();
        currentNumber = int.parse(qMatch.group(1)!);
        final qText = qMatch.group(2)!.trim();
        if (qText.isNotEmpty) {
          questionLines.add(qText);
        }
        currentField = _ParseField.question;
        continue;
      }

      // Skip preamble/title lines before the first Q. entry.
      if (currentNumber == null) continue;

      final aMatch = _answerRegex.firstMatch(line);
      if (aMatch != null) {
        final aText = aMatch.group(1)!.trim();
        if (aText.isNotEmpty) {
          answerLines.add(aText);
        }
        currentField = _ParseField.answer;
        continue;
      }

      // Parenthesized Scripture proof line following an answer.
      if (currentField == _ParseField.answer && line.startsWith('(')) {
        proofLines.add(line);
        currentField = _ParseField.proofs;
        continue;
      }

      // Multi-line continuation for the active field.
      switch (currentField) {
        case _ParseField.question:
          questionLines.add(line);
        case _ParseField.answer:
          answerLines.add(line);
        case _ParseField.proofs:
          proofLines.add(line);
        case _ParseField.none:
          break;
      }
    }

    flushCurrent();
    return results;
  }

  /// Strictly validates parsed catechism entries for count, contiguity,
  /// uniqueness, and non-empty question/answer/scriptureProofs fields.
  static List<CatechismValidationIssue> validate(
    List<ParsedCatechismQuestion> questions, {
    int? expectedCount,
  }) {
    final issues = <CatechismValidationIssue>[];

    if (questions.isEmpty) {
      issues.add(
        const CatechismValidationIssue(
          message: 'Parsed 0 catechism questions.',
        ),
      );
      return issues;
    }

    if (expectedCount != null && questions.length != expectedCount) {
      issues.add(
        CatechismValidationIssue(
          message:
              'Expected $expectedCount catechism questions, found ${questions.length}.',
        ),
      );
    }

    final seenKeys = <String>{};
    var orderingIssueReported = false;

    for (int i = 0; i < questions.length; i++) {
      final q = questions[i];
      final expectedNumber = i + 1;
      final key = '${q.language}:${q.number}';

      if (!seenKeys.add(key)) {
        issues.add(
          CatechismValidationIssue(
            questionNumber: q.number,
            message: 'Duplicate (language, number) entry: ($key).',
          ),
        );
      }

      if (!orderingIssueReported && q.number != expectedNumber) {
        orderingIssueReported = true;
        issues.add(
          CatechismValidationIssue(
            questionNumber: q.number,
            message:
                'Non-contiguous or out-of-order numbering: expected Q. $expectedNumber at position ${i + 1}, found Q. ${q.number}.',
          ),
        );
      }

      if (q.question.trim().isEmpty) {
        issues.add(
          CatechismValidationIssue(
            questionNumber: q.number,
            message: 'Question text is empty.',
          ),
        );
      }

      if (q.answer.trim().isEmpty) {
        issues.add(
          CatechismValidationIssue(
            questionNumber: q.number,
            message: 'Answer text is empty.',
          ),
        );
      }

      if (q.scriptureProofs.trim().isEmpty) {
        issues.add(
          CatechismValidationIssue(
            questionNumber: q.number,
            message: 'Scripture proofs are missing or empty.',
          ),
        );
      }
    }

    return issues;
  }
}
