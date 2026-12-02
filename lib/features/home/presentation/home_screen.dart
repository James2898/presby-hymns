import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:presby_hymns/core/theme/app_colors.dart';
import 'package:presby_hymns/features/report/models/report_models.dart';
import 'package:presby_hymns/features/report/providers/report_providers.dart';
import 'package:presby_hymns/features/report/widgets/report_issue_sheet.dart';

import 'providers/home_search_provider.dart';
import 'widgets/catalog_card.dart';
import 'widgets/hero_banner.dart';
import 'widgets/search_bar_widget.dart';
import 'widgets/search_results_dropdown.dart';

final homeAppVersionProvider = FutureProvider<String>((ref) {
  return ref.watch(reportServiceProvider).loadAppVersion();
});

class HomeScreen extends ConsumerStatefulWidget {
  final void Function(int hymnId, int? hymnNumber, String language)?
  onHymnSelected;
  final void Function(String language)? onBrowseCatalog;
  final VoidCallback? onBrowseReadings;
  final VoidCallback? onBrowseCatechism;

  const HomeScreen({
    super.key,
    this.onHymnSelected,
    this.onBrowseCatalog,
    this.onBrowseReadings,
    this.onBrowseCatechism,
  });

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final searchState = ref.watch(homeSearchProvider);
    final rawVersion = ref.watch(homeAppVersionProvider).value;
    final versionLabel =
        rawVersion != null && rawVersion.isNotEmpty && rawVersion != 'unknown'
        ? 'v$rawVersion'
        : null;

    return Scaffold(
      backgroundColor: AppColors.canvasEn,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const HeroBanner(),
            const SizedBox(height: 16),
            SearchBarWidget(
              controller: _searchController,
              isLoading: searchState.isLoading,
              onChanged: (val) {
                ref.read(homeSearchProvider.notifier).onQueryChanged(val);
              },
              onClear: () {
                _searchController.clear();
                ref.read(homeSearchProvider.notifier).clearQuery();
              },
            ),
            if (searchState.query.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              SearchResultsDropdown(
                results: searchState.results,
                onHymnSelected: (hymnId, number, language) {
                  if (widget.onHymnSelected != null) {
                    widget.onHymnSelected!(hymnId, number, language);
                  }
                },
              ),
            ],
            const SizedBox(height: 20),
            CatalogCard(
              title: 'Hymns',
              description: 'English and Tagalog liturgical hymns with lyrics and chords where available.',
              primaryColor: AppColors.primary,
              topBarColor: AppColors.primary,
              buttonLabel: 'Browse Hymns',
              onTap: () {
                widget.onBrowseCatalog?.call('ALL');
              },
            ),
            const SizedBox(height: 16),
            CatalogCard(
              title: 'Tugunang Pagbasa',
              description: 'Mga tugunang pagbasa mula sa Banal na Kasulatan para sa pagsamba.',
              primaryColor: AppColors.accentText,
              topBarColor: AppColors.accent,
              buttonLabel: 'Tingnan ang mga Pagbasa',
              onTap: () {
                widget.onBrowseReadings?.call();
              },
            ),
            const SizedBox(height: 16),
            CatalogCard(
              title: 'Westminster Shorter Catechism',
              description: 'Foundational Reformed questions and answers on Christian faith and duty.',
              primaryColor: AppColors.primary,
              topBarColor: AppColors.primary,
              buttonLabel: 'Browse Catechism',
              onTap: () {
                widget.onBrowseCatechism?.call();
              },
            ),
            const SizedBox(height: 20),
            Center(
              child: TextButton.icon(
                onPressed: () {
                  showReportIssueSheet(
                    context,
                    reportContext: const ReportContext.general(),
                  );
                },
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.textMuted,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                ),
                icon: const Icon(
                  Icons.flag_outlined,
                  size: 16,
                  color: AppColors.primary,
                ),
                label: const Text(
                  'Report an Issue / Feedback',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Flexible(
                  child: Text(
                    '© 2026 Presbyterian Hymns',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 11.5,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
                if (versionLabel != null) ...[
                  const SizedBox(width: 12),
                  Text(
                    versionLabel,
                    style: const TextStyle(
                      fontFamily: 'Space Grotesk',
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
      ),
    );
  }
}
