import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:presby_hymns/core/theme/app_colors.dart';
import 'package:presby_hymns/features/report/models/report_models.dart';
import 'package:presby_hymns/features/report/providers/report_providers.dart';
import 'package:presby_hymns/features/report/widgets/report_issue_sheet.dart';

import 'providers/home_search_provider.dart';
import 'widgets/catalog_card.dart';
import 'widgets/catalog_icons.dart';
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
  final VoidCallback? onBrowseConfession;

  const HomeScreen({
    super.key,
    this.onHymnSelected,
    this.onBrowseCatalog,
    this.onBrowseReadings,
    this.onBrowseCatechism,
    this.onBrowseConfession,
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

  Widget _buildCatalogCards({required bool compact}) {
    final cardGap = compact ? 6.0 : 12.0;
    final iconSize = compact ? 20.0 : 22.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CatalogCard(
          compact: compact,
          title: 'Hymns',
          description:
              'English and Tagalog liturgical hymns with lyrics and chords where available.',
          leadingIcon: CatalogIcon(
            kind: CatalogIconKind.hymnal,
            color: AppColors.primary,
            size: iconSize,
          ),
          primaryColor: AppColors.primary,
          topBarColor: AppColors.primary,
          buttonLabel: 'Browse Hymns',
          onTap: () {
            widget.onBrowseCatalog?.call('ALL');
          },
        ),
        SizedBox(height: cardGap),
        CatalogCard(
          compact: compact,
          title: 'Tugunang Pagbasa',
          description:
              'Mga tugunang pagbasa mula sa Banal na Kasulatan para sa pagsamba.',
          leadingIcon: CatalogIcon(
            kind: CatalogIconKind.readings,
            color: AppColors.accentText,
            size: iconSize,
          ),
          primaryColor: AppColors.accentText,
          topBarColor: AppColors.accent,
          buttonLabel: 'Tingnan ang mga Pagbasa',
          onTap: () {
            widget.onBrowseReadings?.call();
          },
        ),
        SizedBox(height: cardGap),
        CatalogCard(
          compact: compact,
          title: 'Westminster Shorter Catechism',
          description:
              'Foundational Reformed questions and answers on Christian faith and duty.',
          leadingIcon: CatalogIcon(
            kind: CatalogIconKind.catechism,
            color: AppColors.primary,
            size: iconSize,
          ),
          primaryColor: AppColors.primary,
          topBarColor: AppColors.primary,
          buttonLabel: 'Browse Catechism',
          onTap: () {
            widget.onBrowseCatechism?.call();
          },
        ),
        SizedBox(height: cardGap),
        CatalogCard(
          compact: compact,
          title: 'Westminster Confession of Faith',
          description:
              'Historic 1647 Reformed confession of Christian doctrine in 33 chapters with Scripture proofs.',
          leadingIcon: CatalogIcon(
            kind: CatalogIconKind.confession,
            color: AppColors.primary,
            size: iconSize,
          ),
          primaryColor: AppColors.primary,
          topBarColor: AppColors.primary,
          buttonLabel: 'Browse Confession',
          onTap: () {
            widget.onBrowseConfession?.call();
          },
        ),
      ],
    );
  }

  Widget _buildFooter({required bool compact, required String? versionLabel}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              padding: EdgeInsets.symmetric(
                horizontal: 12,
                vertical: compact ? 4 : 6,
              ),
            ),
            icon: Icon(
              Icons.flag_outlined,
              size: compact ? 14 : 15,
              color: AppColors.primary,
            ),
            label: Text(
              'Report an Issue / Feedback',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: compact ? 12 : 12.5,
                fontWeight: FontWeight.w500,
                color: AppColors.primary,
              ),
            ),
          ),
        ),
        SizedBox(height: compact ? 4 : 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Flexible(
              child: Text(
                '© 2026 Presbyterian Hymns',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 11,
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
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final searchState = ref.watch(homeSearchProvider);
    final rawVersion = ref.watch(homeAppVersionProvider).value;
    final versionLabel =
        rawVersion != null && rawVersion.isNotEmpty && rawVersion != 'unknown'
        ? 'v$rawVersion'
        : null;
    final isSearching = searchState.query.trim().isNotEmpty;

    return Scaffold(
      backgroundColor: AppColors.canvasEn,
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxHeight < 730;
            final allowLandscapeScroll = constraints.maxHeight < 600;
            final outerPadding = EdgeInsets.symmetric(
              horizontal: 16,
              vertical: compact ? 8 : 12,
            );
            final sectionGap = compact ? 8.0 : 12.0;

            final searchBar = SearchBarWidget(
              compact: compact,
              controller: _searchController,
              isLoading: searchState.isLoading,
              onChanged: (val) {
                ref.read(homeSearchProvider.notifier).onQueryChanged(val);
              },
              onClear: () {
                _searchController.clear();
                ref.read(homeSearchProvider.notifier).clearQuery();
              },
            );

            final searchDropdown = SearchResultsDropdown(
              results: searchState.results,
              onHymnSelected: (hymnId, number, language) {
                widget.onHymnSelected?.call(hymnId, number, language);
              },
            );

            // Fallback scroll only on ultra-short viewports (e.g. phone landscape).
            if (allowLandscapeScroll) {
              return SingleChildScrollView(
                padding: outerPadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    HeroBanner(compact: true),
                    SizedBox(height: sectionGap),
                    searchBar,
                    if (isSearching) ...[
                      const SizedBox(height: 8),
                      searchDropdown,
                    ],
                    SizedBox(height: sectionGap),
                    _buildCatalogCards(compact: true),
                    SizedBox(height: sectionGap),
                    _buildFooter(compact: true, versionLabel: versionLabel),
                  ],
                ),
              );
            }

            return Padding(
              padding: outerPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  HeroBanner(compact: compact),
                  SizedBox(height: sectionGap),
                  searchBar,
                  SizedBox(height: compact ? 8 : 14),
                  Expanded(
                    child: Stack(
                      children: [
                        LayoutBuilder(
                          builder: (context, innerConstraints) {
                            return SingleChildScrollView(
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  minHeight: innerConstraints.maxHeight,
                                ),
                                child: IntrinsicHeight(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      _buildCatalogCards(compact: compact),
                                      const SizedBox(height: 12),
                                      const Spacer(),
                                      _buildFooter(
                                        compact: compact,
                                        versionLabel: versionLabel,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                        if (isSearching)
                          Positioned.fill(
                            child: ColoredBox(
                              color: AppColors.canvasEn,
                              child: SingleChildScrollView(
                                padding: EdgeInsets.only(
                                  bottom: MediaQuery.viewInsetsOf(context)
                                      .bottom,
                                ),
                                child: searchDropdown,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
