import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/app_colors.dart';
import 'features/catechism/presentation/catechism_detail_screen.dart';
import 'features/catechism/presentation/catechism_list_screen.dart';
import 'features/confession/presentation/confession_detail_screen.dart';
import 'features/confession/presentation/confession_list_screen.dart';
import 'features/home/presentation/home_screen.dart';
import 'features/index/index_screen.dart';
import 'features/index/providers/index_provider.dart';
import 'features/reader/reader_screen.dart';
import 'features/readings/presentation/reading_detail_screen.dart';
import 'features/readings/presentation/readings_list_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: PresbyHymnsApp()));
}

class PresbyHymnsApp extends StatelessWidget {
  const PresbyHymnsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Presbyterian Hymns',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          primary: AppColors.primary,
          secondary: AppColors.accent,
          surface: AppColors.canvasEn,
        ),
        scaffoldBackgroundColor: AppColors.canvasEn,
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
        ),
      ),
      home: const HomeNavigationHost(),
    );
  }
}

class HomeNavigationHost extends ConsumerWidget {
  const HomeNavigationHost({super.key});

  void _openReader(BuildContext context, int hymnId, String language) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ReaderScreen(hymnId: hymnId, initialLanguage: language),
      ),
    );
  }

  void _openIndex(BuildContext context, WidgetRef ref, String language) {
    if (language.toUpperCase() == 'TL') {
      ref.read(indexTabProvider.notifier).state = IndexTab.tagalog;
    } else if (language.toUpperCase() == 'EN') {
      ref.read(indexTabProvider.notifier).state = IndexTab.english;
    } else {
      ref.read(indexTabProvider.notifier).state = IndexTab.all;
    }

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => IndexScreen(
          onHymnSelected: (hymnId, lang) {
            _openReader(context, hymnId, lang);
          },
        ),
      ),
    );
  }

  void _openReadingsList(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ReadingsListScreen(
          onReadingSelected: (readingId) {
            _openReadingDetail(context, readingId);
          },
        ),
      ),
    );
  }

  void _openReadingDetail(BuildContext context, int readingId) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ReadingDetailScreen(readingId: readingId),
      ),
    );
  }

  void _openCatechismList(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CatechismListScreen(
          onQuestionSelected: (questionNumber) {
            _openCatechismDetail(context, questionNumber);
          },
        ),
      ),
    );
  }

  void _openCatechismDetail(BuildContext context, int questionNumber) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CatechismDetailScreen(questionNumber: questionNumber),
      ),
    );
  }

  void _openConfessionList(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ConfessionListScreen(
          onChapterSelected: (chapterNumber) {
            _openConfessionDetail(context, chapterNumber);
          },
        ),
      ),
    );
  }

  void _openConfessionDetail(BuildContext context, int chapterNumber) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ConfessionDetailScreen(chapterNumber: chapterNumber),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return HomeScreen(
      onHymnSelected: (hymnId, number, language) {
        _openReader(context, hymnId, language);
      },
      onBrowseCatalog: (language) {
        _openIndex(context, ref, language);
      },
      onBrowseReadings: () {
        _openReadingsList(context);
      },
      onBrowseCatechism: () {
        _openCatechismList(context);
      },
      onBrowseConfession: () {
        _openConfessionList(context);
      },
    );
  }
}
