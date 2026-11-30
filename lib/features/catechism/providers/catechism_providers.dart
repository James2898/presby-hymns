import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:presby_hymns/data/database/app_database.dart';

import '../data/catechism_repository.dart';
import '../models/catechism_models.dart';
import '../utils/catechism_search_helper.dart';

const double kCatechismDefaultFontSize = 18.0;
const double kCatechismMinFontSize = 12.0;
const double kCatechismMaxFontSize = 28.0;
const double kCatechismFontSizeStep = 2.0;
const String kCatechismFontSizePrefKey = 'catechism_font_size';

final catechismRepositoryProvider = Provider<CatechismRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return CatechismRepository(db);
});

class CatechismLanguageNotifier extends Notifier<String> {
  @override
  String build() => 'EN';

  void setLanguage(String language) {
    final normalized = language.toUpperCase() == 'TL' ? 'TL' : 'EN';
    state = normalized;
  }

  void toggle() {
    state = state == 'EN' ? 'TL' : 'EN';
  }
}

final catechismLanguageProvider =
    NotifierProvider<CatechismLanguageNotifier, String>(
      CatechismLanguageNotifier.new,
    );

final catechismListProvider = FutureProvider<List<CatechismQuestion>>((ref) {
  final repo = ref.watch(catechismRepositoryProvider);
  final language = ref.watch(catechismLanguageProvider);
  return repo.getQuestions(language: language);
});

class CatechismSearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void setQuery(String query) {
    state = query;
  }

  void clear() {
    state = '';
  }
}

final catechismSearchQueryProvider =
    NotifierProvider<CatechismSearchQueryNotifier, String>(
      CatechismSearchQueryNotifier.new,
    );

final filteredCatechismQuestionsProvider =
    Provider<AsyncValue<List<CatechismQuestion>>>((ref) {
      final questionsAsync = ref.watch(catechismListProvider);
      final rawQuery = ref.watch(catechismSearchQueryProvider);

      return questionsAsync.whenData((questions) {
        final trimmed = rawQuery.trim();
        if (trimmed.isEmpty) return questions;

        return questions
            .where((q) => CatechismSearchHelper.matchesQuestion(q, trimmed))
            .toList();
      });
    });

final catechismDetailProvider = FutureProvider.family<CatechismQuestion?, int>((
  ref,
  questionNumber,
) {
  final repo = ref.watch(catechismRepositoryProvider);
  final language = ref.watch(catechismLanguageProvider);
  return repo.getQuestionByNumber(questionNumber, language: language);
});

final adjacentCatechismQuestionsProvider =
    FutureProvider.family<AdjacentQuestions, int>((ref, questionNumber) {
      final repo = ref.watch(catechismRepositoryProvider);
      final language = ref.watch(catechismLanguageProvider);
      return repo.getAdjacentQuestions(questionNumber, language: language);
    });

class CatechismFontSizeNotifier extends Notifier<double> {
  bool _userModified = false;

  @override
  double build() {
    var disposed = false;
    ref.onDispose(() => disposed = true);

    Future.microtask(() async {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getDouble(kCatechismFontSizePrefKey);
      if (!disposed && !_userModified && saved != null) {
        state = saved.clamp(kCatechismMinFontSize, kCatechismMaxFontSize);
      }
    });

    return kCatechismDefaultFontSize;
  }

  Future<void> adjust(double delta) async {
    _userModified = true;
    final next = (state + delta).clamp(
      kCatechismMinFontSize,
      kCatechismMaxFontSize,
    );
    state = next;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(kCatechismFontSizePrefKey, next);
  }

  Future<void> increase() => adjust(kCatechismFontSizeStep);

  Future<void> decrease() => adjust(-kCatechismFontSizeStep);
}

final catechismFontSizeProvider =
    NotifierProvider<CatechismFontSizeNotifier, double>(
      CatechismFontSizeNotifier.new,
    );
