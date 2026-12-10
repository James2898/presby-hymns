import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:presby_hymns/core/theme/app_colors.dart';
import 'package:presby_hymns/core/widgets/catalog_list_intro.dart';

import '../models/confession_models.dart';
import '../providers/confession_providers.dart';
import 'confession_detail_screen.dart';

const String kConfessionCatalogDescription =
    'Historic 1647 Reformed confession of Christian doctrine in 33 chapters with Scripture proofs.';

class ConfessionListScreen extends ConsumerStatefulWidget {
  final ValueChanged<int>? onChapterSelected;

  const ConfessionListScreen({super.key, this.onChapterSelected});

  @override
  ConsumerState<ConfessionListScreen> createState() =>
      _ConfessionListScreenState();
}

class _ConfessionListScreenState extends ConsumerState<ConfessionListScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _searchController.clear();
        ref.read(confessionSearchQueryProvider.notifier).clear();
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
    ref.read(confessionSearchQueryProvider.notifier).clear();
  }

  void _openChapter(int chapterNumber) {
    if (widget.onChapterSelected != null) {
      widget.onChapterSelected!(chapterNumber);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ConfessionDetailScreen(chapterNumber: chapterNumber),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final query = ref.watch(confessionSearchQueryProvider);
    final filteredAsync = ref.watch(filteredConfessionChaptersProvider);

    return Scaffold(
      backgroundColor: AppColors.canvasEn,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).maybePop(),
          tooltip: 'Back',
        ),
        titleSpacing: 0,
        title: const Row(
          children: [
            Icon(Icons.menu_book_rounded, color: Colors.white, size: 22),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Westminster Confession of Faith',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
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
            color: AppColors.canvasEn,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              child: TextField(
                controller: _searchController,
                onChanged: (val) {
                  ref
                      .read(confessionSearchQueryProvider.notifier)
                      .setQuery(val);
                },
                decoration: InputDecoration(
                  hintText: 'Search by chapter, title, or text...',
                  hintStyle: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textMuted,
                  ),
                  prefixIcon: const Icon(
                    Icons.search,
                    color: AppColors.primary,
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
                    'Failed to load confession chapters: $err',
                    style: const TextStyle(color: Colors.red),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              data: (chapters) {
                if (chapters.isEmpty) {
                  final trimmed = query.trim();
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            trimmed.isEmpty
                                ? 'No confession chapters available.'
                                : 'No chapters found matching "$trimmed".',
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
                  itemCount: chapters.length + 1,
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return const CatalogListIntro(
                        text: kConfessionCatalogDescription,
                      );
                    }
                    final item = chapters[index - 1];
                    return _ConfessionListCard(
                      item: item,
                      onTap: () => _openChapter(item.chapter.chapterNumber),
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

class _ConfessionListCard extends StatelessWidget {
  final ConfessionChapterWithSections item;
  final VoidCallback onTap;

  const _ConfessionListCard({required this.item, required this.onTap});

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
                        '${item.chapter.chapterNumber}',
                        style: const TextStyle(
                          fontFamily: 'Space Grotesk',
                          fontSize: 32,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                          height: 1.0,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    item.chapter.title,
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
