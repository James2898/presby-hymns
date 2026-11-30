import 'package:drift/drift.dart';
import 'package:presby_hymns/data/database/app_database.dart';

import '../models/catechism_models.dart';

class CatechismRepository {
  final AppDatabase _db;

  CatechismRepository(this._db);

  Future<List<CatechismQuestion>> getQuestions({String language = 'EN'}) {
    return (_db.select(_db.catechismQuestions)
          ..where((tbl) => tbl.language.equals(language))
          ..orderBy([
            (tbl) =>
                OrderingTerm(expression: tbl.number, mode: OrderingMode.asc),
          ]))
        .get();
  }

  Future<CatechismQuestion?> getQuestionByNumber(
    int number, {
    String language = 'EN',
  }) {
    return (_db.select(_db.catechismQuestions)..where(
          (tbl) => tbl.language.equals(language) & tbl.number.equals(number),
        ))
        .getSingleOrNull();
  }

  Future<AdjacentQuestions> getAdjacentQuestions(
    int currentNumber, {
    String language = 'EN',
  }) async {
    final prev =
        await (_db.select(_db.catechismQuestions)
              ..where(
                (tbl) =>
                    tbl.language.equals(language) &
                    tbl.number.isSmallerThan(Variable(currentNumber)),
              )
              ..orderBy([
                (tbl) => OrderingTerm(
                  expression: tbl.number,
                  mode: OrderingMode.desc,
                ),
              ])
              ..limit(1))
            .getSingleOrNull();

    final next =
        await (_db.select(_db.catechismQuestions)
              ..where(
                (tbl) =>
                    tbl.language.equals(language) &
                    tbl.number.isBiggerThan(Variable(currentNumber)),
              )
              ..orderBy([
                (tbl) => OrderingTerm(
                  expression: tbl.number,
                  mode: OrderingMode.asc,
                ),
              ])
              ..limit(1))
            .getSingleOrNull();

    return (previous: prev, next: next);
  }
}
