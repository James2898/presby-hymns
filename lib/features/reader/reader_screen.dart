import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:presby_hymns/core/theme/app_colors.dart';
import 'package:presby_hymns/core/utils/wakelock_helper.dart';
import 'package:presby_hymns/features/reader/models/reader_models.dart';
import 'package:presby_hymns/features/reader/providers/reader_providers.dart';
import 'package:presby_hymns/features/reader/widgets/cue_bar.dart';
import 'package:presby_hymns/features/reader/widgets/empty_counterpart_view.dart';
import 'package:presby_hymns/features/reader/widgets/lyrics_canvas.dart';
import 'package:presby_hymns/features/reader/widgets/reader_header.dart';
import 'package:presby_hymns/features/reader/widgets/reader_metadata_card.dart';
import 'package:presby_hymns/features/reader/widgets/song_controls_toolbar.dart';
import 'package:presby_hymns/features/reader/youtube/hymn_youtube_player_island.dart';

class ReaderScreen extends ConsumerStatefulWidget {
  final int hymnId;
  final String initialLanguage;

  const ReaderScreen({
    super.key,
    required this.hymnId,
    this.initialLanguage = 'EN',
  });

  @override
  ConsumerState<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends ConsumerState<ReaderScreen> {
  late int _currentHymnId;
  late String _currentLanguage;
  ReaderHymnData? _cachedDataForCurrentHymn;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _currentHymnId = widget.hymnId;
    _currentLanguage = widget.initialLanguage;

    // AC-16: Screen wake lock active during reading
    safeSetWakelock(true);
  }

  @override
  void dispose() {
    // Release wake lock when exiting reader
    safeSetWakelock(false);
    _scrollController.dispose();
    super.dispose();
  }

  void _switchLanguage(String newLang) {
    if (_currentLanguage == newLang) return;
    setState(() {
      _currentLanguage = newLang;
    });
    // D22 & spec: Language switch resets scroll to top
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0.0);
    }
  }

  void _navigateToHymn(int newHymnId) {
    if (_currentHymnId == newHymnId) return;
    setState(() {
      _currentHymnId = newHymnId;
      _cachedDataForCurrentHymn = null;
    });
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0.0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final readerAsync = ref.watch(readerDataProvider((hymnId: _currentHymnId, lang: _currentLanguage)));

    // AC-11 & AC-12: Canvas tinting (EN: Alabaster Mist, TL: Sandstone)
    final canvasBackgroundColor = _currentLanguage.toUpperCase() == 'TL'
        ? AppColors.canvasTl
        : AppColors.canvasEn;

    if (readerAsync.hasValue) {
      final loaded = readerAsync.value;
      _cachedDataForCurrentHymn = loaded != null && loaded.hymn.id == _currentHymnId ? loaded : null;
    }

    // Keep the existing reader subtree mounted while switching EN <-> TL on the
    // same hymn so active YouTube playback (keyed by _currentHymnId) is uninterrupted.
    final effectiveData = readerAsync.hasValue
        ? readerAsync.value
        : (readerAsync.isLoading &&
                  !readerAsync.hasError &&
                  _cachedDataForCurrentHymn?.hymn.id == _currentHymnId
              ? _cachedDataForCurrentHymn
              : null);

    if (readerAsync.isLoading && effectiveData == null) {
      return Scaffold(
        backgroundColor: canvasBackgroundColor,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (readerAsync.hasError && effectiveData == null) {
      return Scaffold(
        backgroundColor: canvasBackgroundColor,
        body: Center(child: Text('Error loading hymn: ${readerAsync.error}')),
      );
    }

    final data = effectiveData;
    if (data == null) {
      return Scaffold(
        backgroundColor: canvasBackgroundColor,
        appBar: AppBar(title: const Text('Hymn Not Found')),
        body: const Center(child: Text('This hymn does not exist in the database.')),
      );
    }

    final isUnnumbered = data.hymn.hymnNumber == null;
    final adjacentAsync = isUnnumbered
        ? null
        : ref.watch(adjacentHymnsProvider(data.hymn.hymnNumber));
    final prevHymn = adjacentAsync?.value?.previous;
    final nextHymn = adjacentAsync?.value?.next;

    final originalKey = data.hymn.originalKey;
    final prefsKey = (hymnId: _currentHymnId, originalKey: originalKey);
    final prefs = ref.watch(readerPreferencesProvider(prefsKey));
    final prefsNotifier = ref.read(readerPreferencesProvider(prefsKey).notifier);
    final cueKey = ref.watch(cueKeyProvider);

    // AC-17: Empty state fallback for untranslated songs
    final isMissingCounterpart = data.currentText.id == -1 || data.currentText.verseCount == 0;

    return Scaffold(
      backgroundColor: canvasBackgroundColor,
      appBar: ReaderHeader(
        currentLang: _currentLanguage,
        isUnnumbered: isUnnumbered,
        onLanguageChanged: _switchLanguage,
        hymnNumber: data.hymn.hymnNumber,
        hymnTitle: isMissingCounterpart ? 'Hymn #${data.hymn.hymnNumber}' : data.currentText.title,
        soundingKey: prefs.soundingKey,
        originalKey: originalKey,
        capo: prefs.capo,
        prevHymnNumber: prevHymn?.hymnNumber,
        nextHymnNumber: nextHymn?.hymnNumber,
        onPreviousHymn: prevHymn != null ? () => _navigateToHymn(prevHymn.id) : null,
        onNextHymn: nextHymn != null ? () => _navigateToHymn(nextHymn.id) : null,
      ),
      bottomNavigationBar: isMissingCounterpart
          ? null
          : CueBar(
              soundingKey: prefs.soundingKey,
              cueKey: cueKey,
              onCueKeyChanged: (newKey) => ref.read(cueKeyProvider.notifier).setCueKey(newKey),
            ),
      body: isMissingCounterpart
          ? EmptyCounterpartView(
              targetLanguage: _currentLanguage,
              onReturn: () => _switchLanguage(_currentLanguage == 'TL' ? 'EN' : 'TL'),
            )
          : SingleChildScrollView(
              controller: _scrollController,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Header & Metadata
                  ReaderMetadataCard(
                    hymnNumber: data.hymn.hymnNumber,
                    title: data.currentText.title,
                    soundingKey: prefs.soundingKey,
                    capo: prefs.capo,
                    meter: data.hymn.meter,
                    author: data.currentText.author,
                    translator: data.currentText.translator,
                    year: data.currentText.year,
                  ),

                  // AC-14: Collapsible Song Controls toolbar
                  SongControlsToolbar(
                    hasChords: data.currentText.hasChords == 1,
                    soundingKey: prefs.soundingKey,
                    originalKey: originalKey,
                    capo: prefs.capo,
                    fontSize: prefs.fontSize,
                    lineSpacing: prefs.lineSpacing,
                    textAlign: prefs.textAlign,
                    hideChords: prefs.hideChords,
                    onTransposeStep: (step) => prefsNotifier.transpose(step),
                    onSelectKey: (k) => prefsNotifier.setSoundingKey(k),
                    onReset: () => prefsNotifier.resetKeyAndCapo(),
                    onSelectCapo: (c) => prefsNotifier.setCapo(c),
                    onSelectCaged: (shape) => prefsNotifier.setCagedShape(shape),
                    onAdjustFontSize: (delta) => prefsNotifier.adjustFontSize(delta),
                    onAdjustLineSpacing: (delta) => prefsNotifier.adjustLineSpacing(delta),
                    onSelectTextAlign: (align) => prefsNotifier.setTextAlign(align),
                    onToggleHideChords: () => prefsNotifier.toggleHideChords(),
                  ),

                  // Disposable Island: lazy-loaded collapsible YouTube player keyed by hymnId
                  HymnYoutubePlayerIsland(
                    key: ValueKey(_currentHymnId),
                    hymnId: _currentHymnId,
                    hymnNumber: data.hymn.hymnNumber,
                    hymnTitle: data.currentText.title,
                    language: _currentLanguage,
                    soundingKey: prefs.soundingKey,
                    originalKey: originalKey,
                    capo: prefs.capo,
                  ),

                  // AC-13: Synchronized ChordPro layout
                  LyricsCanvas(
                    songDoc: data.songDoc,
                    originalKey: originalKey,
                    soundingKey: prefs.soundingKey,
                    capo: prefs.capo,
                    fontSize: prefs.fontSize,
                    lineSpacing: prefs.lineSpacing,
                    textAlign: prefs.textAlign,
                    hideChords: prefs.hideChords,
                    language: _currentLanguage,
                  ),

                  // Next and Previous Numbered Hymn Navigation Row
                  if (!isUnnumbered && (prevHymn != null || nextHymn != null)) ...[
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        if (prevHymn != null)
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                                side: const BorderSide(color: AppColors.borderStrong),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              icon: const Icon(
                                Icons.arrow_back,
                                size: 16,
                                color: AppColors.primary,
                              ),
                              label: Text(
                                'Hymn #${prevHymn.hymnNumber}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontFamily: 'Space Grotesk',
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                              onPressed: () => _navigateToHymn(prevHymn.id),
                            ),
                          ),
                        if (prevHymn != null && nextHymn != null)
                          const SizedBox(width: 12),
                        if (nextHymn != null)
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                                side: const BorderSide(color: AppColors.borderStrong),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              iconAlignment: IconAlignment.end,
                              icon: const Icon(
                                Icons.arrow_forward,
                                size: 16,
                                color: AppColors.primary,
                              ),
                              label: Text(
                                'Hymn #${nextHymn.hymnNumber}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontFamily: 'Space Grotesk',
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                              onPressed: () => _navigateToHymn(nextHymn.id),
                            ),
                          ),
                      ],
                    ),
                  ],

                  // Bottom spacing for docked Cue Bar
                  const SizedBox(height: 20),
                ],
              ),
            ),
    );
  }
}