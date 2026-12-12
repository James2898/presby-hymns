import 'package:drift/drift.dart';
import 'package:presby_hymns/data/database/app_database.dart';

import '../models/confession_models.dart';

class ConfessionRepository {
  final AppDatabase _db;

  ConfessionRepository(this._db);

  Future<List<ConfessionChapterWithSections>> getChaptersWithSections({
    String language = 'EN',
  }) async {
    final chapters =
        await (_db.select(_db.confessionChapters)
              ..where((tbl) => tbl.language.equals(language))
              ..orderBy([
                (tbl) => OrderingTerm(
                  expression: tbl.chapterNumber,
                  mode: OrderingMode.asc,
                ),
              ]))
            .get();

    if (chapters.isEmpty) return const [];

    final chapterIds = chapters.map((c) => c.id).toList();
    final sections =
        await (_db.select(_db.confessionSections)
              ..where((tbl) => tbl.chapterId.isIn(chapterIds))
              ..orderBy([
                (tbl) => OrderingTerm(
                  expression: tbl.sectionNumber,
                  mode: OrderingMode.asc,
                ),
              ]))
            .get();

    final sectionsByChapterId = <int, List<ConfessionSection>>{};
    for (final section in sections) {
      sectionsByChapterId
          .putIfAbsent(section.chapterId, () => <ConfessionSection>[])
          .add(section);
    }

    return chapters
        .map(
          (chapter) => ConfessionChapterWithSections(
            chapter: chapter,
            sections: List<ConfessionSection>.unmodifiable(
              sectionsByChapterId[chapter.id] ?? const <ConfessionSection>[],
            ),
          ),
        )
        .toList();
  }

  Future<ConfessionChapterWithSections?> getChapterDetail(
    int chapterNumber, {
    String language = 'EN',
  }) async {
    final chapter =
        await (_db.select(_db.confessionChapters)..where(
              (tbl) =>
                  tbl.language.equals(language) &
                  tbl.chapterNumber.equals(chapterNumber),
            ))
            .getSingleOrNull();

    if (chapter == null) return null;

    final sections =
        await (_db.select(_db.confessionSections)
              ..where((tbl) => tbl.chapterId.equals(chapter.id))
              ..orderBy([
                (tbl) => OrderingTerm(
                  expression: tbl.sectionNumber,
                  mode: OrderingMode.asc,
                ),
              ]))
            .get();

    return ConfessionChapterWithSections(
      chapter: chapter,
      sections: List<ConfessionSection>.unmodifiable(sections),
    );
  }

  Future<AdjacentConfessionChapters> getAdjacentChapters(
    int currentChapterNumber, {
    String language = 'EN',
  }) async {
    final prev =
        await (_db.select(_db.confessionChapters)
              ..where(
                (tbl) =>
                    tbl.language.equals(language) &
                    tbl.chapterNumber.isSmallerThan(
                      Variable(currentChapterNumber),
                    ),
              )
              ..orderBy([
                (tbl) => OrderingTerm(
                  expression: tbl.chapterNumber,
                  mode: OrderingMode.desc,
                ),
              ])
              ..limit(1))
            .getSingleOrNull();

    final next =
        await (_db.select(_db.confessionChapters)
              ..where(
                (tbl) =>
                    tbl.language.equals(language) &
                    tbl.chapterNumber.isBiggerThan(
                      Variable(currentChapterNumber),
                    ),
              )
              ..orderBy([
                (tbl) => OrderingTerm(
                  expression: tbl.chapterNumber,
                  mode: OrderingMode.asc,
                ),
              ])
              ..limit(1))
            .getSingleOrNull();

    return (previous: prev, next: next);
  }
}
