import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:presby_hymns/core/theme/app_colors.dart';
import 'package:presby_hymns/data/database/app_database.dart';
import 'package:presby_hymns/features/report/models/report_models.dart';
import 'package:presby_hymns/features/report/widgets/report_overflow_menu.dart';

import '../providers/catechism_providers.dart';

class CatechismDetailScreen extends ConsumerStatefulWidget {
  final int questionNumber;

  const CatechismDetailScreen({super.key, required this.questionNumber});

  @override
  ConsumerState<CatechismDetailScreen> createState() =>
      _CatechismDetailScreenState();
}

class _CatechismDetailScreenState extends ConsumerState<CatechismDetailScreen> {
  late int _currentQuestionNumber;
  final ScrollController _scrollController = ScrollController();
  bool _isProofsExpanded = false;

  @override
  void initState() {
    super.initState();
    _currentQuestionNumber = widget.questionNumber;
    _setWakelock(true);
  }

  @override
  void dispose() {
    _setWakelock(false);
    _scrollController.dispose();
    super.dispose();
  }

  void _setWakelock(bool enable) {
    try {
      final future = enable ? WakelockPlus.enable() : WakelockPlus.disable();
      future.catchError((_) {});
    } catch (_) {
      // Ignore platform channel unavailability in headless widget tests.
    }
  }

  void _navigateToQuestion(int targetNumber) {
    if (_currentQuestionNumber == targetNumber) return;
    setState(() {
      _currentQuestionNumber = targetNumber;
      _isProofsExpanded = false;
    });
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0.0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final language = ref.watch(catechismLanguageProvider);
    final isTagalog = language == 'TL';
    final canvasColor = isTagalog ? AppColors.canvasTl : AppColors.canvasEn;
    final detailAsync = ref.watch(
      catechismDetailProvider(_currentQuestionNumber),
    );
    final fontSize = ref.watch(catechismFontSizeProvider);
    final fontSizeNotifier = ref.read(catechismFontSizeProvider.notifier);

    return detailAsync.when(
      loading: () => Scaffold(
        backgroundColor: canvasColor,
        body: const Center(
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
            'Shorter Catechism',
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
              'Error loading question: $err',
              style: const TextStyle(color: Colors.red),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
      data: (question) {
        if (question == null) {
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
                'Question Not Found',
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
                      'This catechism question does not exist in the database.',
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

        final adjacentAsync = ref.watch(
          adjacentCatechismQuestionsProvider(question.number),
        );
        final prevQuestion = adjacentAsync.value?.previous;
        final nextQuestion = adjacentAsync.value?.next;

        final canDecrease = fontSize > kCatechismMinFontSize;
        final canIncrease = fontSize < kCatechismMaxFontSize;

        return Scaffold(
          backgroundColor: canvasColor,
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
            title: Container(
              height: 36,
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: AppColors.surfaceSubtle,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _DetailLangButton(
                    label: 'English',
                    isSelected: !isTagalog,
                    onTap: () {
                      ref
                          .read(catechismLanguageProvider.notifier)
                          .setLanguage('EN');
                    },
                  ),
                  _DetailLangButton(
                    label: 'Tagalog',
                    isSelected: isTagalog,
                    onTap: () {
                      ref
                          .read(catechismLanguageProvider.notifier)
                          .setLanguage('TL');
                    },
                  ),
                ],
              ),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.arrow_back_ios_new, size: 16),
                color: prevQuestion != null
                    ? AppColors.primary
                    : AppColors.borderStrong,
                tooltip: prevQuestion != null
                    ? 'Previous Question (Q.${prevQuestion.number})'
                    : 'No Previous Question',
                onPressed: prevQuestion != null
                    ? () => _navigateToQuestion(prevQuestion.number)
                    : null,
              ),
              IconButton(
                icon: const Icon(Icons.arrow_forward_ios, size: 16),
                color: nextQuestion != null
                    ? AppColors.primary
                    : AppColors.borderStrong,
                tooltip: nextQuestion != null
                    ? 'Next Question (Q.${nextQuestion.number})'
                    : 'No Next Question',
                onPressed: nextQuestion != null
                    ? () => _navigateToQuestion(nextQuestion.number)
                    : null,
              ),
              ReportOverflowMenu(
                reportContext: ReportContext.catechism(
                  number: question.number,
                  questionText: question.question,
                  language: language,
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
                _CatechismHeaderCard(
                  question: question,
                  isTagalog: isTagalog,
                ),
                if (isTagalog) ...[
                  const SizedBox(height: 10),
                  const _DetailReviewNotice(),
                ],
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
                _QuestionAnswerCard(
                  question: question,
                  fontSize: fontSize,
                  isTagalog: isTagalog,
                ),
                const SizedBox(height: 12),
                _ScriptureProofsCard(
                  scriptureProofs: question.scriptureProofs,
                  isExpanded: _isProofsExpanded,
                  isTagalog: isTagalog,
                  onToggle: () {
                    setState(() {
                      _isProofsExpanded = !_isProofsExpanded;
                    });
                  },
                ),
                if (prevQuestion != null || nextQuestion != null) ...[
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      if (prevQuestion != null)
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
                              isTagalog
                                  ? 'Tanong ${prevQuestion.number}'
                                  : 'Question ${prevQuestion.number}',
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
                                _navigateToQuestion(prevQuestion.number),
                          ),
                        ),
                      if (prevQuestion != null && nextQuestion != null)
                        const SizedBox(width: 12),
                      if (nextQuestion != null)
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
                              isTagalog
                                  ? 'Tanong ${nextQuestion.number}'
                                  : 'Question ${nextQuestion.number}',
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
                                _navigateToQuestion(nextQuestion.number),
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

class _DetailLangButton extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _DetailLangButton({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            color: isSelected ? Colors.white : AppColors.textMuted,
          ),
        ),
      ),
    );
  }
}

class _CatechismHeaderCard extends StatelessWidget {
  final CatechismQuestion question;
  final bool isTagalog;

  const _CatechismHeaderCard({
    required this.question,
    required this.isTagalog,
  });

  @override
  Widget build(BuildContext context) {
    final topBarColor = isTagalog ? AppColors.accent : AppColors.primary;
    final badgeBg = isTagalog ? AppColors.accentSoft : AppColors.primaryTint;
    final badgeFg = isTagalog ? AppColors.accentText : AppColors.primary;
    final badgeBorder = isTagalog ? AppColors.accent : AppColors.primary;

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
          Container(height: 4, color: topBarColor),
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
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: badgeBorder, width: 1),
                  ),
                  child: Text(
                    isTagalog
                        ? 'Tanong ${question.number}'
                        : 'Question ${question.number}',
                    style: TextStyle(
                      fontFamily: 'Space Grotesk',
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.4,
                      color: badgeFg,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  isTagalog
                      ? 'Maikling Katesismo ng Westminster'
                      : 'Westminster Shorter Catechism',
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

class _DetailReviewNotice extends StatelessWidget {
  const _DetailReviewNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.accentSoft,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.accent),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(
              Icons.info_outline_rounded,
              size: 16,
              color: AppColors.accentText,
            ),
          ),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Paunawa: Ang salin sa Tagalog ay kasalukuyang sinusuri pa.',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.accentText,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TextSizeControlBar extends StatelessWidget {
  final double fontSize;
  final bool canDecrease;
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

class _QuestionAnswerCard extends StatelessWidget {
  final CatechismQuestion question;
  final double fontSize;
  final bool isTagalog;

  const _QuestionAnswerCard({
    required this.question,
    required this.fontSize,
    required this.isTagalog,
  });

  @override
  Widget build(BuildContext context) {
    final labelColor = isTagalog ? AppColors.accentText : AppColors.primary;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            isTagalog ? 'TANONG' : 'QUESTION',
            style: TextStyle(
              fontFamily: 'Space Grotesk',
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.7,
              color: labelColor,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            question.question,
            style: TextStyle(
              fontFamily: 'Source Serif 4',
              fontSize: fontSize,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 18),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 18),
          Text(
            isTagalog ? 'SAGOT' : 'ANSWER',
            style: TextStyle(
              fontFamily: 'Space Grotesk',
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.7,
              color: labelColor,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            question.answer,
            style: TextStyle(
              fontFamily: 'Source Serif 4',
              fontSize: fontSize,
              fontWeight: FontWeight.w400,
              color: AppColors.textPrimary,
              height: 1.55,
            ),
          ),
        ],
      ),
    );
  }
}

class _ScriptureProofsCard extends StatelessWidget {
  final String scriptureProofs;
  final bool isExpanded;
  final bool isTagalog;
  final VoidCallback onToggle;

  const _ScriptureProofsCard({
    required this.scriptureProofs,
    required this.isExpanded,
    required this.isTagalog,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final accentColor = isTagalog ? AppColors.accentText : AppColors.primary;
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
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onToggle,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.menu_book_outlined,
                      size: 18,
                      color: accentColor,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        isTagalog
                            ? 'Mga Patunay sa Kasulatan'
                            : 'Scripture Proofs',
                        style: TextStyle(
                          fontFamily: 'Space Grotesk',
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: accentColor,
                        ),
                      ),
                    ),
                    Icon(
                      isExpanded ? Icons.expand_less : Icons.expand_more,
                      color: accentColor,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (isExpanded) ...[
            const Divider(height: 1, color: AppColors.border),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                scriptureProofs,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                  height: 1.5,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
