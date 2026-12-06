import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:presby_hymns/core/chordpro/chordpro_parser.dart';
import 'package:presby_hymns/features/reader/widgets/cue_bar.dart';
import 'package:presby_hymns/features/reader/widgets/lyrics_canvas.dart';

void main() {
  const sampleChordPro = '''
{title: Amazing Grace}
{key: G}
{start_of_verse: 1}
A-[G]mazing grace! how [C]sweet the [G]sound,
That saved a wretch like [D7]me!
{end_of_verse}
''';

  final sampleDoc = ChordProParser.parse(sampleChordPro);

  Widget buildCanvas({
    required String originalKey,
    required String soundingKey,
    int capo = 0,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: LyricsCanvas(
            songDoc: sampleDoc,
            originalKey: originalKey,
            soundingKey: soundingKey,
            capo: capo,
            fontSize: 19,
            hideChords: false,
            language: 'EN',
          ),
        ),
      ),
    );
  }

  group('LyricsCanvas chord transposition & capo', () {
    testWidgets('renders original chords when untransposed (capo 0)', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildCanvas(originalKey: 'G', soundingKey: 'G', capo: 0),
      );

      expect(find.text('G'), findsNWidgets(2));
      expect(find.text('C'), findsOneWidget);
      expect(find.text('D7'), findsOneWidget);
    });

    testWidgets('transposes chords up when soundingKey changes (G -> A)', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildCanvas(originalKey: 'G', soundingKey: 'A', capo: 0),
      );

      expect(find.text('A'), findsNWidgets(2));
      expect(find.text('D'), findsOneWidget);
      expect(find.text('E7'), findsOneWidget);
      expect(find.text('G'), findsNothing);
      expect(find.text('C'), findsNothing);
      expect(find.text('D7'), findsNothing);
    });

    testWidgets('transposes chords with flat spelling into flat key (G -> F)', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildCanvas(originalKey: 'G', soundingKey: 'F', capo: 0),
      );

      expect(find.text('F'), findsNWidgets(2));
      expect(find.text('Bb'), findsOneWidget);
      expect(find.text('C7'), findsOneWidget);
    });

    testWidgets(
      'applies capo to transposed sounding chords (orig G -> key A, capo 2 -> G shapes)',
      (tester) async {
        await tester.pumpWidget(
          buildCanvas(originalKey: 'G', soundingKey: 'A', capo: 2),
        );

        expect(find.text('G'), findsNWidgets(2));
        expect(find.text('C'), findsOneWidget);
        expect(find.text('D7'), findsOneWidget);
        expect(find.text('F'), findsNothing);
        expect(find.text('A#'), findsNothing);
      },
    );
  });

  group('CueBar sharp-key asset path resolution', () {
    test('maps sharp keys to URL-safe Sharp filenames without #', () {
      expect(cueAssetPathForKey('F#'), equals('audio/cue/FSharp4.ogg'));
      expect(cueAssetPathForKey('F#m'), equals('audio/cue/FSharp4.ogg'));
      expect(cueAssetPathForKey('C#'), equals('audio/cue/CSharp4.ogg'));
      expect(cueAssetPathForKey('G'), equals('audio/cue/G4.ogg'));
      expect(cueAssetPathForKey('Eb'), equals('audio/cue/Eb4.ogg'));
    });

    test('every selectable cue key resolves to an existing asset without #', () {
      const keys = [
        'C', 'C#', 'Db', 'D', 'D#', 'Eb', 'E', 'F', 'F#', 'Gb',
        'G', 'G#', 'Ab', 'A', 'A#', 'Bb', 'B',
      ];
      for (final key in keys) {
        final assetPath = cueAssetPathForKey(key);
        expect(assetPath.contains('#'), isFalse);
        expect(
          File('assets/$assetPath').existsSync(),
          isTrue,
          reason: 'Expected assets/$assetPath to exist for key $key',
        );
      }
    });
  });
}
