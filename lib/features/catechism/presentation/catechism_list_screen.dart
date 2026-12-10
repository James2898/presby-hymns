import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:presby_hymns/core/theme/app_colors.dart';
import 'package:presby_hymns/core/widgets/catalog_list_intro.dart';
import 'package:presby_hymns/data/database/app_database.dart';

import '../providers/catechism_providers.dart';
import 'catechism_detail_screen.dart';

class CatechismListScreen extends ConsumerStatefulWidget {
  final ValueChanged<int>? onQuestionSelected;

  const CatechismListScreen({super.key, this.onQuestionSelected});

  @override
  ConsumerState<CatechismListScreen> createState() =>
      _CatechismListScreenState();
}

class _CatechismListScreenState extends ConsumerState<CatechismListScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _searchController.clear();
        ref.read(catechismSearchQueryProvider.notifier).clear();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _searchController.clear();
    ref.read(catechismSearchQueryProvider.notifier).clear();
  }

  void _openQuestion(int questionNumber) {
    if (widget.onQuestionSelected != null) {
      widget.onQuestionSelected!(questionNumber);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CatechismDetailScreen(questionNumber: questionNumber),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final query = ref.watch(catechismSearchQueryProvider);
    final language = ref.watch(catechismLanguageProvider);
    final isTagalog = language == 'TL';
    final canvasColor = isTagalog ? AppColors.canvasTl : AppColors.canvasEn;
    final accentColor = isTagalog ? AppColors.accentText : AppColors.primary;
    final filteredAsync = ref.watch(filteredCatechismQuestionsProvider);

    return Scaffold(
      backgroundColor: canvasColor,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).maybePop(),
          tooltip: 'Back',
        ),
        titleSpacing: 0,
        title: Row(
          children: [
            const Icon(Icons.menu_book_rounded, color: Colors.white, size: 22),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                isTagalog
                    ? 'Maikling Katesismo'
                    : 'Westminster Shorter Catechism',
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: 'Space Grotesk',
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  letterSpacing: 0.3,
                ),
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Container(
            color: canvasColor,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (val) {
                      ref
                          .read(catechismSearchQueryProvider.notifier)
                          .setQuery(val);
                    },
                    decoration: InputDecoration(
                      hintText: isTagalog
                          ? 'Maghanap gamit ang numero, tanong, o sagot...'
                          : 'Search by number, question, or answer...',
                      hintStyle: const TextStyle(
                        fontSize: 14,
                        color: AppColors.textMuted,
                      ),
                      prefixIcon: Icon(
                        Icons.search,
                        color: accentColor,
                        size: 20,
                      ),
                      suffixIcon: query.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, size: 18),
                              tooltip: 'Clear search',
                              onPressed: _clearSearch,
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                _CatechismLanguageToggle(
                  selectedLanguage: language,
                  onSelect: (lang) {
                    ref
                        .read(catechismLanguageProvider.notifier)
                        .setLanguage(lang);
                  },
                ),
                if (isTagalog) ...[
                  const SizedBox(height: 10),
                  const _TranslationReviewNotice(compact: false),
                ],
              ],
            ),
          ),
          Expanded(
            child: filteredAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
              error: (err, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'Failed to load catechism questions: $err',
                    style: const TextStyle(color: Colors.red),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              data: (questions) {
                if (questions.isEmpty) {
                  final trimmed = query.trim();
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            trimmed.isEmpty
                                ? 'No catechism questions available.'
                                : 'No questions found matching "$trimmed".',
                            style: const TextStyle(
                              fontSize: 15,
                              color: AppColors.textMuted,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          if (trimmed.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            OutlinedButton.icon(
                              onPressed: _clearSearch,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.primary,
                                side: const BorderSide(
                                  color: AppColors.borderStrong,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              icon: const Icon(Icons.clear, size: 16),
                              label: const Text('Clear search'),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  itemCount: questions.length + 1,
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return const CatalogListIntro(
                        text: 'Foundational Reformed questions and answers on Christian faith and duty.',
                      );
                    }
                    final question = questions[index - 1];
                    return _CatechismListCard(
                      question: question,
                      numberColor: accentColor,
                      onTap: () => _openQuestion(question.number),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _CatechismLanguageToggle extends StatelessWidget {
  final String selectedLanguage;
  final ValueChanged<String> onSelect;

  const _CatechismLanguageToggle({
    required this.selectedLanguage,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          _buildOption(
            label: 'English',
            code: 'EN',
            activeBg: AppColors.primary,
            activeFg: Colors.white,
          ),
          const SizedBox(width: 4),
          _buildOption(
            label: 'Tagalog',
            code: 'TL',
            activeBg: AppColors.accent,
            activeFg: Colors.white,
          ),
        ],
      ),
    );
  }

  Widget _buildOption({
    required String label,
    required String code,
    required Color activeBg,
    required Color activeFg,
  }) {
    final isSelected = selectedLanguage == code;
    return Expanded(
      child: Material(
        color: isSelected ? activeBg : Colors.transparent,
        borderRadius: BorderRadius.circular(7),
        child: InkWell(
          borderRadius: BorderRadius.circular(7),
          onTap: () => onSelect(code),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Center(
              child: Text(
                label,
                style: TextStyle(
                  fontFamily: 'Space Grotesk',
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: isSelected ? activeFg : AppColors.textMuted,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TranslationReviewNotice extends StatelessWidget {
  final bool compact;

  const _TranslationReviewNotice({required this.compact});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(compact ? 10 : 12),
      decoration: BoxDecoration(
        color: AppColors.accentSoft,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.accent),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(
              Icons.info_outline_rounded,
              size: 18,
              color: AppColors.accentText,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!compact) ...[
                  const Text(
                    'Paunawa sa Salin',
                    style: TextStyle(
                      fontFamily: 'Space Grotesk',
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.accentText,
                    ),
                  ),
                  const SizedBox(height: 2),
                ],
                Text(
                  compact
                      ? 'Paunawa: Ang salin sa Tagalog ay kasalukuyang sinusuri pa.'
                      : 'Ang salin sa Tagalog ng Maikling Katesismo ng Westminster ay kasalukuyang sinusuri pa. Maaari kang lumipat sa English anumang oras para sa orihinal na teksto.',
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.accentText,
                    height: 1.4,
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

class _CatechismListCard extends StatelessWidget {
  final CatechismQuestion question;
  final Color numberColor;
  final VoidCallback onTap;

  const _CatechismListCard({
    required this.question,
    required this.numberColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SizedBox(
                  width: 44,
                  height: 48,
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '${question.number}',
                        style: TextStyle(
                          fontFamily: 'Space Grotesk',
                          fontSize: 32,
                          fontWeight: FontWeight.w700,
                          color: numberColor,
                          height: 1.0,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    question.question,
                    style: const TextStyle(
                      fontFamily: 'Space Grotesk',
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                      height: 1.3,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: AppColors.textMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
