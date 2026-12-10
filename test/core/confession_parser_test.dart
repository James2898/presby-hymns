import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:presby_hymns/core/confession/confession_parser.dart';

void main() {
  group('ConfessionParser Roman numeral helpers', () {
    test('converts 1..33 round-trip between int and Roman numerals', () {
      expect(ConfessionParser.intToRoman(1), equals('I'));
      expect(ConfessionParser.intToRoman(4), equals('IV'));
      expect(ConfessionParser.intToRoman(19), equals('XIX'));
      expect(ConfessionParser.intToRoman(33), equals('XXXIII'));

      for (var i = 1; i <= 33; i++) {
        final roman = ConfessionParser.intToRoman(i);
        expect(ConfessionParser.romanToInt(roman), equals(i));
        expect(ConfessionParser.romanToInt(roman.toLowerCase()), equals(i));
      }
    });

    test('returns null on invalid or non-canonical Roman numeral strings', () {
      expect(ConfessionParser.romanToInt(''), isNull);
      expect(ConfessionParser.romanToInt('IIII'), isNull);
      expect(ConfessionParser.romanToInt('VV'), isNull);
      expect(ConfessionParser.romanToInt('ABC'), isNull);
      expect(ConfessionParser.romanToInt('IC'), isNull);
    });
  });

  group(
    'ConfessionParser on raw_content/Westminster Confession of Faith.md',
    () {
      test(
        'parses all 33 chapters and 172 sections with zero validation issues',
        () {
          final file = File('raw_content/Westminster Confession of Faith.md');
          expect(file.existsSync(), isTrue);

          final raw = file.readAsStringSync();
          final chapters = ConfessionParser.parse(raw, language: 'EN');
          final issues = ConfessionParser.validate(
            chapters,
            expectedChapterCount: 33,
          );

          expect(
            issues,
            isEmpty,
            reason: issues.map((e) => e.toString()).join('\n'),
          );
          expect(chapters.length, equals(33));

          final totalSections = chapters.fold<int>(
            0,
            (sum, c) => sum + c.sections.length,
          );
          expect(totalSections, equals(172));

          // Chapter I §II Canon blocks (Option A)
          final ch1Sec2 = chapters[0].sections[1];
          expect(ch1Sec2.body, contains('#### Of the Old Testament'));
          expect(ch1Sec2.body, contains('#### Of the New Testament'));
          expect(ch1Sec2.body, contains('^[a]'));

          // Chapter II §II proofs realigned a..m
          final ch2Sec2Proofs = chapters[1].sections[1].scriptureProofs.split(
            '\n',
          );
          expect(ch2Sec2Proofs.length, equals(13));
          expect(ch2Sec2Proofs[9].startsWith('j. '), isTrue);
          expect(ch2Sec2Proofs[12].startsWith('m. '), isTrue);

          // Chapter XIX ordered VI then VII
          expect(
            chapters[18].sections[5].body,
            startsWith('Although true believers'),
          );
          expect(
            chapters[18].sections[6].body,
            startsWith('Neither are the forementioned uses'),
          );

          // 4 repaired Scripture citations
          expect(
            chapters[21].sections[1].scriptureProofs,
            contains('Ezra 10:5'),
          );
          expect(
            chapters[26].sections[3].scriptureProofs,
            isNot(contains('Mat 28:19-20, 19;')),
          );
          expect(
            chapters[28].sections[3].scriptureProofs,
            contains('1 Cor 10:16.'),
          );
          expect(
            chapters[28].sections[3].scriptureProofs,
            contains('Mark 14:23;'),
          );
        },
      );

      test(
        'fails fast on non-contiguous chapters, sections, or empty fields',
        () {
          const brokenMd = '''
## Chapter 1. First Chapter

### I
Body one.^[a]

**Scripture Proofs:**
- a. Gen 1:1.

### III
Skipped section two.

**Scripture Proofs:**
- a. Gen 1:2.

## Chapter 3.

### I


**Scripture Proofs:**
''';
          final parsed = ConfessionParser.parse(brokenMd);
          final issues = ConfessionParser.validate(
            parsed,
            expectedChapterCount: 2,
          );

          expect(
            issues.any(
              (i) =>
                  i.message.contains('Non-contiguous or out-of-order section'),
            ),
            isTrue,
          );
          expect(
            issues.any(
              (i) =>
                  i.message.contains('Non-contiguous or out-of-order chapter'),
            ),
            isTrue,
          );
          expect(
            issues.any((i) => i.message.contains('Chapter title is empty')),
            isTrue,
          );
          expect(
            issues.any((i) => i.message.contains('Section body is empty')),
            isTrue,
          );
          expect(
            issues.any(
              (i) =>
                  i.message.contains('Scripture proofs are missing or empty'),
            ),
            isTrue,
          );
        },
      );
    },
  );
}
