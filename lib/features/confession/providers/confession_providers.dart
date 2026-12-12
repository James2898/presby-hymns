import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:presby_hymns/data/database/app_database.dart';

import '../data/confession_repository.dart';
import '../models/confession_models.dart';
import '../utils/confession_search_helper.dart';

const double kConfessionDefaultFontSize = 18.0;
const double kConfessionMinFontSize = 12.0;
const double kConfessionMaxFontSize = 28.0;
const double kConfessionFontSizeStep = 2.0;
const String kConfessionFontSizePrefKey = 'confession_font_size';

final confessionRepositoryProvider = Provider<ConfessionRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return ConfessionRepository(db);
});

final confessionListProvider =
    FutureProvider<List<ConfessionChapterWithSections>>((ref) {
      final repo = ref.watch(confessionRepositoryProvider);
      return repo.getChaptersWithSections(language: 'EN');
    });

class ConfessionSearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void setQuery(String query) {
    state = query;
  }

  void clear() {
    state = '';
  }
}

final confessionSearchQueryProvider =
    NotifierProvider<ConfessionSearchQueryNotifier, String>(
      ConfessionSearchQueryNotifier.new,
    );

final filteredConfessionChaptersProvider =
    Provider<AsyncValue<List<ConfessionChapterWithSections>>>((ref) {
      final chaptersAsync = ref.watch(confessionListProvider);
      final rawQuery = ref.watch(confessionSearchQueryProvider);

      return chaptersAsync.whenData((chapters) {
        final trimmed = rawQuery.trim();
        if (trimmed.isEmpty) return chapters;

        return chapters
            .where((c) => ConfessionSearchHelper.matchesChapter(c, trimmed))
            .toList();
      });
    });

final confessionDetailProvider =
    FutureProvider.family<ConfessionChapterWithSections?, int>((
      ref,
      chapterNumber,
    ) {
      final repo = ref.watch(confessionRepositoryProvider);
      return repo.getChapterDetail(chapterNumber, language: 'EN');
    });

final adjacentConfessionChaptersProvider =
    FutureProvider.family<AdjacentConfessionChapters, int>((
      ref,
      chapterNumber,
    ) {
      final repo = ref.watch(confessionRepositoryProvider);
      return repo.getAdjacentChapters(chapterNumber, language: 'EN');
    });

class ConfessionFontSizeNotifier extends Notifier<double> {
  bool _userModified = false;

  @override
  double build() {
    var disposed = false;
    ref.onDispose(() => disposed = true);

    Future.microtask(() async {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getDouble(kConfessionFontSizePrefKey);
      if (!disposed && !_userModified && saved != null) {
        state = saved.clamp(kConfessionMinFontSize, kConfessionMaxFontSize);
      }
    });

    return kConfessionDefaultFontSize;
  }

  Future<void> adjust(double delta) async {
    _userModified = true;
    final next = (state + delta).clamp(
      kConfessionMinFontSize,
      kConfessionMaxFontSize,
    );
    state = next;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(kConfessionFontSizePrefKey, next);
  }

  Future<void> increase() => adjust(kConfessionFontSizeStep);

  Future<void> decrease() => adjust(-kConfessionFontSizeStep);
}

final confessionFontSizeProvider =
    NotifierProvider<ConfessionFontSizeNotifier, double>(
      ConfessionFontSizeNotifier.new,
    );
