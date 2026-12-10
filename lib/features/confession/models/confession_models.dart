import 'package:presby_hymns/data/database/app_database.dart';

class ConfessionChapterWithSections {
  final ConfessionChapter chapter;
  final List<ConfessionSection> sections;
  final String searchableBody;

  static final RegExp _superscriptMarkerRegex = RegExp(r'\^\[[a-z]\]');

  ConfessionChapterWithSections({required this.chapter, required this.sections})
    : searchableBody = sections
          .map((s) => s.body.replaceAll(_superscriptMarkerRegex, ''))
          .join(' ');
}

typedef AdjacentConfessionChapters = ({
  ConfessionChapter? previous,
  ConfessionChapter? next,
});
