import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'connection/connection_native.dart'
    if (dart.library.js_interop) 'connection/connection_web.dart';

part 'app_database.g.dart';

class Hymns extends Table {
  IntColumn get id => integer()();
  IntColumn get hymnNumber => integer().nullable().unique()();
  TextColumn get tuneName => text().nullable()();
  TextColumn get meter => text().nullable()();
  TextColumn get originalKey => text()();

  @override
  Set<Column> get primaryKey => {id};
}

class HymnTexts extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get hymnId => integer().references(Hymns, #id)();
  TextColumn get language => text()();
  TextColumn get title => text()();
  TextColumn get sortTitle => text()();
  TextColumn get author => text().nullable()();
  TextColumn get translator => text().nullable()();
  TextColumn get year => text().nullable()();
  IntColumn get verseCount => integer()();
  IntColumn get hasChords => integer()();
  TextColumn get chordproBody => text()();
  TextColumn get lyricsText => text()();
  TextColumn get firstLine => text()();
}

class ResponsiveReadings extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get language => text()();
  IntColumn get number => integer()();
  TextColumn get title => text()();
  TextColumn get sortTitle => text()();
  TextColumn get scriptureReference => text()();

  @override
  List<Set<Column>> get uniqueKeys => [
    {language, number},
  ];
}

class ResponsiveReadingLines extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get readingId => integer().references(ResponsiveReadings, #id)();
  IntColumn get lineOrder => integer()();
  TextColumn get role => text()();
  TextColumn get textContent => text().named('text')();

  @override
  List<Set<Column>> get uniqueKeys => [
    {readingId, lineOrder},
  ];
}

class CatechismQuestions extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get language => text()();
  IntColumn get number => integer()();
  TextColumn get question => text()();
  TextColumn get answer => text()();
  TextColumn get scriptureProofs => text()();

  @override
  List<Set<Column>> get uniqueKeys => [
    {language, number},
  ];
}

class ConfessionChapters extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get language => text()();
  IntColumn get chapterNumber => integer()();
  TextColumn get title => text()();

  @override
  List<Set<Column>> get uniqueKeys => [
    {language, chapterNumber},
  ];
}

class ConfessionSections extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get chapterId => integer().references(ConfessionChapters, #id)();
  IntColumn get sectionNumber => integer()();
  TextColumn get body => text()();
  TextColumn get scriptureProofs => text()();

  @override
  List<Set<Column>> get uniqueKeys => [
    {chapterId, sectionNumber},
  ];
}

@DriftDatabase(
  tables: [
    Hymns,
    HymnTexts,
    ResponsiveReadings,
    ResponsiveReadingLines,
    CatechismQuestions,
    ConfessionChapters,
    ConfessionSections,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? e]) : super(e ?? openAppDatabaseConnection());

  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
    },
    onUpgrade: (m, from, to) async {
      if (from < 3) {
        await m.createTable(catechismQuestions);
      }
      if (from < 4) {
        await m.createTable(confessionChapters);
        await m.createTable(confessionSections);
      }
    },
  );
}

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(() => db.close());
  return db;
});
