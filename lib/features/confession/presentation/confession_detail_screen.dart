import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:presby_hymns/core/confession/confession_parser.dart';
import 'package:presby_hymns/core/theme/app_colors.dart';
import 'package:presby_hymns/core/utils/wakelock_helper.dart';
import 'package:presby_hymns/data/database/app_database.dart';
import 'package:presby_hymns/features/report/models/report_models.dart';
import 'package:presby_hymns/features/report/widgets/report_overflow_menu.dart';

import '../providers/confession_providers.dart';

class ConfessionDetailScreen extends ConsumerStatefulWidget {
  final int chapterNumber;

  const ConfessionDetailScreen({super.key, required this.chapterNumber});

  @override
  ConsumerState<ConfessionDetailScreen> createState() =>
      _ConfessionDetailScreenState();
}

class _ConfessionDetailScreenState
    extends ConsumerState<ConfessionDetailScreen> {
  late int _currentChapterNumber;
  final ScrollController _scrollController = ScrollController();
  final Set<int> _expandedProofSections = <int>{};

  @override
  void initState() {
    super.initState();
    _currentChapterNumber = widget.chapterNumber;
    safeSetWakelock(true);
  }

  @override
  void dispose() {
    safeSetWakelock(false);
    _scrollController.dispose();
    super.dispose();
  }

  void _navigateToChapter(int targetChapterNumber) {
    if (_currentChapterNumber == targetChapterNumber) return;
    setState(() {
      _currentChapterNumber = targetChapterNumber;
      _expandedProofSections.clear();
    });
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0.0);
    }
  }

  void _toggleProofs(int sectionNumber) {
    setState(() {
      if (!_expandedProofSections.add(sectionNumber)) {
        _expandedProofSections.remove(sectionNumber);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(
      confessionDetailProvider(_currentChapterNumber),
    );
    final fontSize = ref.watch(confessionFontSizeProvider);
    final fontSizeNotifier = ref.read(confessionFontSizeProvider.notifier);

    return detailAsync.when(
      loading: () => const Scaffold(
        backgroundColor: AppColors.canvasEn,
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      ),
      error: (err, _) => Scaffold(
        backgroundColor: AppColors.canvasEn,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: AppColors.primary),
            onPressed: () => Navigator.of(context).maybePop(),
            tooltip: 'Back',
          ),
          title: const Text(
            'Westminster Confession',
            style: TextStyle(
              fontFamily: 'Space Grotesk',
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Error loading chapter: $err',
              style: const TextStyle(color: Colors.red),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
      data: (detail) {
        if (detail == null) {
          return Scaffold(
            backgroundColor: AppColors.canvasEn,
            appBar: AppBar(
              backgroundColor: Colors.transparent,
              elevation: 0,
              scrolledUnderElevation: 0,
              leading: IconButton(
                icon: const Icon(Icons.arrow_back, color: AppColors.primary),
                onPressed: () => Navigator.of(context).maybePop(),
                tooltip: 'Back',
              ),
              title: const Text(
                'Chapter Not Found',
                style: TextStyle(
                  fontFamily: 'Space Grotesk',
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'This confession chapter does not exist in the database.',
                      style: TextStyle(
                        fontSize: 15,
                        color: AppColors.textPrimary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: () => Navigator.of(context).maybePop(),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        side: const BorderSide(color: AppColors.borderStrong),
                      ),
                      icon: const Icon(Icons.arrow_back, size: 16),
                      label: const Text('Back'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        final chapter = detail.chapter;
        final adjacentAsync = ref.watch(
          adjacentConfessionChaptersProvider(chapter.chapterNumber),
        );
        final prevChapter = adjacentAsync.value?.previous;
        final nextChapter = adjacentAsync.value?.next;

        final canDecrease = fontSize > kConfessionMinFontSize;
        final canIncrease = fontSize < kConfessionMaxFontSize;

        return Scaffold(
          backgroundColor: AppColors.canvasEn,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            scrolledUnderElevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: AppColors.primary),
              onPressed: () => Navigator.of(context).maybePop(),
              tooltip: 'Back',
            ),
            titleSpacing: 0,
            title: const Text(
              'Westminster Confession',
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Space Grotesk',
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
                letterSpacing: 0.4,
              ),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.arrow_back_ios_new, size: 16),
                color: prevChapter != null
                    ? AppColors.primary
                    : AppColors.borderStrong,
                tooltip: prevChapter != null
                    ? 'Previous Chapter (Ch. ${prevChapter.chapterNumber})'
                    : 'No Previous Chapter',
                onPressed: prevChapter != null
                    ? () => _navigateToChapter(prevChapter.chapterNumber)
                    : null,
              ),
              IconButton(
                icon: const Icon(Icons.arrow_forward_ios, size: 16),
                color: nextChapter != null
                    ? AppColors.primary
                    : AppColors.borderStrong,
                tooltip: nextChapter != null
                    ? 'Next Chapter (Ch. ${nextChapter.chapterNumber})'
                    : 'No Next Chapter',
                onPressed: nextChapter != null
                    ? () => _navigateToChapter(nextChapter.chapterNumber)
                    : null,
              ),
              ReportOverflowMenu(
                reportContext: ReportContext.confession(
                  chapterNumber: chapter.chapterNumber,
                  chapterTitle: chapter.title,
                  language: chapter.language,
                ),
              ),
            ],
          ),
          body: SingleChildScrollView(
            controller: _scrollController,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _ConfessionHeaderCard(chapter: chapter),
                const SizedBox(height: 12),
                _TextSizeControlBar(
                  fontSize: fontSize,
                  canDecrease: canDecrease,
                  canIncrease: canIncrease,
                  onDecrease: canDecrease
                      ? () => fontSizeNotifier.decrease()
                      : null,
                  onIncrease: canIncrease
                      ? () => fontSizeNotifier.increase()
                      : null,
                ),
                const SizedBox(height: 12),
                for (final section in detail.sections) ...[
                  _ConfessionSectionCard(
                    section: section,
                    fontSize: fontSize,
                    isProofsExpanded: _expandedProofSections.contains(
                      section.sectionNumber,
                    ),
                    onToggleProofs: () => _toggleProofs(section.sectionNumber),
                  ),
                  const SizedBox(height: 12),
                ],
                if (prevChapter != null || nextChapter != null) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      if (prevChapter != null)
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                vertical: 12,
                                horizontal: 8,
                              ),
                              side: const BorderSide(
                                color: AppColors.borderStrong,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            icon: const Icon(
                              Icons.arrow_back,
                              size: 16,
                              color: AppColors.primary,
                            ),
                            label: Text(
                              'Chapter ${prevChapter.chapterNumber}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: 'Space Grotesk',
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                            onPressed: () =>
                                _navigateToChapter(prevChapter.chapterNumber),
                          ),
                        ),
                      if (prevChapter != null && nextChapter != null)
                        const SizedBox(width: 12),
                      if (nextChapter != null)
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                vertical: 12,
                                horizontal: 8,
                              ),
                              side: const BorderSide(
                                color: AppColors.borderStrong,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            iconAlignment: IconAlignment.end,
                            icon: const Icon(
                              Icons.arrow_forward,
                              size: 16,
                              color: AppColors.primary,
                            ),
                            label: Text(
                              'Chapter ${nextChapter.chapterNumber}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: 'Space Grotesk',
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                            onPressed: () =>
                                _navigateToChapter(nextChapter.chapterNumber),
                          ),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 24),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ConfessionHeaderCard extends StatelessWidget {
  final ConfessionChapter chapter;

  const _ConfessionHeaderCard({required this.chapter});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(height: 4, color: AppColors.primary),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryTint,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.primary, width: 1),
                  ),
                  child: Text(
                    'Chapter ${chapter.chapterNumber}',
                    style: const TextStyle(
                      fontFamily: 'Space Grotesk',
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.4,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  chapter.title,
                  style: const TextStyle(
                    fontFamily: 'Space Grotesk',
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TextSizeControlBar extends StatelessWidget {
  final bool canDecrease;
  final double fontSize;
  final bool canIncrease;
  final VoidCallback? onDecrease;
  final VoidCallback? onIncrease;

  const _TextSizeControlBar({
    required this.fontSize,
    required this.canDecrease,
    required this.canIncrease,
    required this.onDecrease,
    required this.onIncrease,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'TEXT SIZE',
            style: TextStyle(
              fontFamily: 'Space Grotesk',
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.7,
              color: AppColors.primary,
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Tooltip(
                message: 'Decrease text size',
                child: OutlinedButton(
                  onPressed: onDecrease,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(42, 32),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    side: BorderSide(
                      color: canDecrease
                          ? AppColors.borderStrong
                          : AppColors.border,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                    foregroundColor: AppColors.textPrimary,
                    disabledForegroundColor: AppColors.borderStrong,
                    backgroundColor: AppColors.canvasEn,
                  ),
                  child: const Text(
                    'A-',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Text(
                  '${fontSize.toInt()}px',
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Tooltip(
                message: 'Increase text size',
                child: OutlinedButton(
                  onPressed: onIncrease,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(42, 32),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    side: BorderSide(
                      color: canIncrease
                          ? AppColors.borderStrong
                          : AppColors.border,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                    foregroundColor: AppColors.textPrimary,
                    disabledForegroundColor: AppColors.borderStrong,
                    backgroundColor: AppColors.canvasEn,
                  ),
                  child: const Text(
                    'A+',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ConfessionSectionCard extends StatelessWidget {
  final ConfessionSection section;
  final double fontSize;
  final bool isProofsExpanded;
  final VoidCallback onToggleProofs;

  const _ConfessionSectionCard({
    required this.section,
    required this.fontSize,
    required this.isProofsExpanded,
    required this.onToggleProofs,
  });

  @override
  Widget build(BuildContext context) {
    final roman = ConfessionParser.intToRoman(section.sectionNumber);
    final proofLines = section.scriptureProofs
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'SECTION $roman',
                  style: const TextStyle(
                    fontFamily: 'Space Grotesk',
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.7,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 10),
                _ConfessionBodyView(body: section.body, fontSize: fontSize),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.border),
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onToggleProofs,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.menu_book_outlined,
                      size: 17,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Scripture Proofs',
                        style: TextStyle(
                          fontFamily: 'Space Grotesk',
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    Icon(
                      isProofsExpanded ? Icons.expand_less : Icons.expand_more,
                      color: AppColors.primary,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (isProofsExpanded) ...[
            const Divider(height: 1, color: AppColors.border),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < proofLines.length; i++) ...[
                    _ProofLineRow(line: proofLines[i]),
                    if (i < proofLines.length - 1) const SizedBox(height: 6),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ConfessionBodyView extends StatelessWidget {
  final String body;
  final double fontSize;

  const _ConfessionBodyView({required this.body, required this.fontSize});

  @override
  Widget build(BuildContext context) {
    final blocks = body
        .split('\n\n')
        .map((b) => b.trim())
        .where((b) => b.isNotEmpty)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < blocks.length; i++) ...[
          _buildBlock(blocks[i]),
          if (i < blocks.length - 1) const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _buildBlock(String block) {
    if (block.startsWith('#### ')) {
      final lines = block.split('\n');
      final heading = lines.first.substring(5).trim();
      final content = lines.skip(1).join(' ').trim();
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.canvasEn,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              heading,
              style: const TextStyle(
                fontFamily: 'Space Grotesk',
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
                letterSpacing: 0.3,
              ),
            ),
            if (content.isNotEmpty) ...[
              const SizedBox(height: 6),
              _SuperscriptRichText(
                text: content,
                fontSize: (fontSize - 1).clamp(12.0, 26.0),
              ),
            ],
          ],
        ),
      );
    }

    return _SuperscriptRichText(text: block, fontSize: fontSize);
  }
}

class _SuperscriptRichText extends StatelessWidget {
  final String text;
  final double fontSize;

  static final RegExp _supRegex = RegExp(r'\^\[([a-z])\]');

  const _SuperscriptRichText({required this.text, required this.fontSize});

  @override
  Widget build(BuildContext context) {
    final spans = <InlineSpan>[];
    final supFontSize = (fontSize * 0.62).clamp(9.0, 14.0);
    var cursor = 0;

    for (final match in _supRegex.allMatches(text)) {
      if (match.start > cursor) {
        spans.add(TextSpan(text: text.substring(cursor, match.start)));
      }
      final letter = match.group(1)!;
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.top,
          child: Padding(
            padding: const EdgeInsets.only(left: 1, right: 1),
            child: Text(
              letter,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: supFontSize,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
                height: 1.0,
              ),
            ),
          ),
        ),
      );
      cursor = match.end;
    }

    if (cursor < text.length) {
      spans.add(TextSpan(text: text.substring(cursor)));
    }

    return Text.rich(
      TextSpan(
        style: TextStyle(
          fontFamily: 'Source Serif 4',
          fontSize: fontSize,
          fontWeight: FontWeight.w400,
          color: AppColors.textPrimary,
          height: 1.6,
        ),
        children: spans,
      ),
    );
  }
}

class _ProofLineRow extends StatelessWidget {
  final String line;

  static final RegExp _letterPrefixRegex = RegExp(r'^([a-z]\.)\s*(.+)$');

  const _ProofLineRow({required this.line});

  @override
  Widget build(BuildContext context) {
    final match = _letterPrefixRegex.firstMatch(line);
    if (match == null) {
      return Text(
        line,
        style: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
          color: AppColors.textMuted,
          height: 1.45,
        ),
      );
    }

    return Text.rich(
      TextSpan(
        style: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
          color: AppColors.textMuted,
          height: 1.45,
        ),
        children: [
          TextSpan(
            text: '${match.group(1)} ',
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          TextSpan(text: match.group(2)),
        ],
      ),
    );
  }
}
