import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:presby_hymns/core/catechism/catechism_parser.dart';

void main() {
  group('CatechismParser — Full Source File (107 Questions)', () {
    late List<ParsedCatechismQuestion> questions;

    setUpAll(() {
      final rawFile = File('raw_content/Westminster Shorter Catechism.md');
      expect(rawFile.existsSync(), isTrue);
      questions = CatechismParser.parse(
        rawFile.readAsStringSync(),
        language: 'EN',
      );
    });

    test(
      'parses all 107 contiguous EN questions and passes strict validation',
      () {
        expect(questions.length, equals(107));
        expect(
          questions.map((q) => q.number).toList(),
          equals(List.generate(107, (i) => i + 1)),
        );
        expect(questions.every((q) => q.language == 'EN'), isTrue);

        final issues = CatechismParser.validate(questions, expectedCount: 107);
        expect(
          issues,
          isEmpty,
          reason: 'Unexpected validation issues: $issues',
        );
      },
    );

    test('preserves typographic apostrophes, straight quotes, parentheticals, and varied proof formats', () {
      // Q. 1 — curly apostrophe in Answer
      final q1 = questions[0];
      expect(q1.number, equals(1));
      expect(q1.question, equals('What is the chief end of man?'));
      expect(
        q1.answer,
        equals('Man’s chief end is to glorify God, and to enjoy him for ever.'),
      );
      expect(
        q1.scriptureProofs,
        equals('1 Cor. 10:31; Rom. 11:36; Ps. 73:25-28'),
      );

      // Q. 8 — comma separator in proofs
      expect(
        questions[7].scriptureProofs,
        equals('Ps. 148:8; Isa. 40:26; Dan. 4:35; Acts 4:24-28, Rev. 4:11'),
      );

      // Q. 9 — chapter-only reference (Gen. 1)
      expect(questions[8].scriptureProofs, equals('Gen. 1; Heb. 11:3'));

      // Q. 23 — "with" joiner in proofs
      expect(
        questions[22].scriptureProofs,
        contains('Heb. 12:25 with 2 Cor. 13:3'),
      );

      // Q. 48 — straight double quotes in Q and A
      expect(questions[47].question, contains('"before me,"'));
      expect(questions[47].answer, contains('"before me,"'));

      // Q. 60 — "Ps. 92 title" proof format
      expect(questions[59].scriptureProofs, contains('Ps. 92 title'));

      // Q. 66 — parenthetical clause inside answer must stay in answer, not proofs
      expect(
        questions[65].answer,
        contains(
          '(as far as it shall serve for God’s glory, and their own good)',
        ),
      );
      expect(questions[65].scriptureProofs, equals('Deut. 5:16; Eph. 6:2-3'));

      // Q. 107 — final entry
      final q107 = questions[106];
      expect(q107.number, equals(107));
      expect(
        q107.question,
        equals('What doth the conclusion of the Lord’s Prayer teach us?'),
      );
      expect(
        q107.scriptureProofs,
        equals(
          'Matt. 6:13; Dan. 9:4-9, 16-19; 1 Chr 29:10-13; 1 Cor. 14:16; Rev. 22:20-21',
        ),
      );
    });
  });

  group('CatechismParser — Synthetic Edge Cases & Fail-Fast Validation', () {
    test('handles BOM, CRLF, preamble lines, and multi-line wrapping', () {
      const sample =
          '\uFEFFWESTMINSTER SHORTER CATECHISM\r\n'
          'Text and Scripture Proofs\r\n\r\n'
          'Q. 1. What is the chief\r\n'
          'end of man?\r\n'
          'A. Man’s chief end is to glorify God,\r\n'
          'and to enjoy him for ever.\r\n'
          '(1 Cor. 10:31;\r\n'
          'Rom. 11:36)\r\n';

      final parsed = CatechismParser.parse(sample, language: 'EN');
      expect(parsed.length, equals(1));
      expect(parsed.first.question, equals('What is the chief end of man?'));
      expect(
        parsed.first.answer,
        equals('Man’s chief end is to glorify God, and to enjoy him for ever.'),
      );
      expect(parsed.first.scriptureProofs, equals('1 Cor. 10:31; Rom. 11:36'));
      expect(CatechismParser.validate(parsed, expectedCount: 1), isEmpty);
    });

    test('fails when count != expectedCount', () {
      const sample = '''
Q. 1. First question?
A. First answer.
(Gen. 1:1)
''';
      final parsed = CatechismParser.parse(sample);
      final issues = CatechismParser.validate(parsed, expectedCount: 107);
      expect(issues, isNotEmpty);
      expect(issues.first.message, contains('Expected 107'));
    });

    test('fails on gaps, out-of-order numbers, and duplicates', () {
      // Gap: 1, 3
      final gapParsed = CatechismParser.parse('''
Q. 1. First?
A. Answer one.
(Gen. 1:1)

Q. 3. Third?
A. Answer three.
(Gen. 1:3)
''');
      final gapIssues = CatechismParser.validate(gapParsed, expectedCount: 2);
      expect(
        gapIssues.any((i) => i.message.contains('Non-contiguous')),
        isTrue,
      );

      // Out-of-order: 2, 1
      final outOfOrder = CatechismParser.parse('''
Q. 2. Second?
A. Answer two.
(Gen. 1:2)

Q. 1. First?
A. Answer one.
(Gen. 1:1)
''');
      final orderIssues = CatechismParser.validate(
        outOfOrder,
        expectedCount: 2,
      );
      expect(
        orderIssues.any((i) => i.message.contains('Non-contiguous')),
        isTrue,
      );

      // Duplicate: 1, 1
      final dupParsed = CatechismParser.parse('''
Q. 1. First?
A. Answer one.
(Gen. 1:1)

Q. 1. Duplicate?
A. Answer dup.
(Gen. 1:2)
''');
      final dupIssues = CatechismParser.validate(dupParsed, expectedCount: 2);
      expect(dupIssues.any((i) => i.message.contains('Duplicate')), isTrue);
    });

    test('fails on empty question, empty answer, or missing/empty proofs', () {
      final malformed = [
        const ParsedCatechismQuestion(
          language: 'EN',
          number: 1,
          question: '',
          answer: 'Valid answer.',
          scriptureProofs: 'Gen. 1:1',
        ),
        const ParsedCatechismQuestion(
          language: 'EN',
          number: 2,
          question: 'Valid question?',
          answer: '   ',
          scriptureProofs: 'Gen. 1:2',
        ),
        const ParsedCatechismQuestion(
          language: 'EN',
          number: 3,
          question: 'Valid question?',
          answer: 'Valid answer.',
          scriptureProofs: '',
        ),
      ];

      final issues = CatechismParser.validate(malformed, expectedCount: 3);
      expect(
        issues.any(
          (i) =>
              i.questionNumber == 1 &&
              i.message.contains('Question text is empty'),
        ),
        isTrue,
      );
      expect(
        issues.any(
          (i) =>
              i.questionNumber == 2 &&
              i.message.contains('Answer text is empty'),
        ),
        isTrue,
      );
      expect(
        issues.any(
          (i) =>
              i.questionNumber == 3 && i.message.contains('Scripture proofs'),
        ),
        isTrue,
      );
    });
  });
}
