import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:presby_hymns/core/theme/app_colors.dart';
import 'package:presby_hymns/features/report/models/report_models.dart';
import 'package:presby_hymns/features/report/widgets/report_issue_sheet.dart';

import 'youtube_providers.dart';

enum _YoutubePanelStage { idle, active, error }

/// Self-contained ("Disposable Island") inline collapsible 16:9 YouTube player
/// rendered directly below [SongControlsToolbar] in [ReaderScreen].
///
/// Keyed by `ValueKey(hymnId)` in [ReaderScreen] so switching EN <-> TL
/// preserves active playback while navigating hymns or leaving the screen
/// disposes the player cleanly.
class HymnYoutubePlayerIsland extends ConsumerStatefulWidget {
  final int hymnId;
  final int? hymnNumber;
  final String hymnTitle;
  final String language;
  final String soundingKey;
  final String originalKey;
  final int capo;

  const HymnYoutubePlayerIsland({
    super.key,
    required this.hymnId,
    required this.hymnNumber,
    required this.hymnTitle,
    required this.language,
    required this.soundingKey,
    required this.originalKey,
    required this.capo,
  });

  @override
  ConsumerState<HymnYoutubePlayerIsland> createState() =>
      _HymnYoutubePlayerIslandState();
}

class _HymnYoutubePlayerIslandState
    extends ConsumerState<HymnYoutubePlayerIsland> {
  _YoutubePanelStage _stage = _YoutubePanelStage.idle;
  bool _isVideoVisible = true;
  bool _isPaused = false;
  bool _playerReady = false;
  bool _isRetrying = false;
  String? _activeVideoId;
  String? _errorReason;
  int _playerAttempt = 0;
  Timer? _initTimeoutTimer;

  @override
  void initState() {
    super.initState();
    if (widget.hymnNumber != null) {
      Future<void>.microtask(() {
        if (!mounted) return;
        final catalogAsync = ref.read(hymnYoutubeCatalogProvider);
        if (catalogAsync.hasValue) {
          ref.read(hymnYoutubeCatalogProvider.notifier).ensureFresh();
        }
      });
    }
  }

  @override
  void dispose() {
    _initTimeoutTimer?.cancel();
    super.dispose();
  }

  void _startPlayback(String videoId) {
    _initTimeoutTimer?.cancel();
    final timeout = ref.read(youtubeInitTimeoutProvider);
    setState(() {
      _playerAttempt += 1;
      _stage = _YoutubePanelStage.active;
      _isVideoVisible = true;
      _isPaused = false;
      _playerReady = false;
      _isRetrying = false;
      _activeVideoId = videoId;
      _errorReason = null;
    });

    _initTimeoutTimer = Timer(timeout, () {
      if (!mounted || _stage != _YoutubePanelStage.active || _playerReady) {
        return;
      }
      _handlePlayerError('Timed out initializing player');
    });
  }

  void _handlePlayerReady() {
    _playerReady = true;
    _initTimeoutTimer?.cancel();
  }

  void _handlePausedChanged(bool paused) {
    if (!mounted ||
        _stage != _YoutubePanelStage.active ||
        _isPaused == paused) {
      return;
    }
    setState(() {
      _isPaused = paused;
    });
  }

  void _handlePlayerError(String reason) {
    if (!mounted || _stage != _YoutubePanelStage.active) return;
    _initTimeoutTimer?.cancel();
    setState(() {
      _stage = _YoutubePanelStage.error;
      _errorReason = reason;
      _isRetrying = false;
    });
  }

  void _toggleVideoVisibility() {
    if (_stage != _YoutubePanelStage.active) return;
    setState(() {
      _isVideoVisible = !_isVideoVisible;
    });
  }

  void _stopAndReset() {
    _initTimeoutTimer?.cancel();
    setState(() {
      _stage = _YoutubePanelStage.idle;
      _isVideoVisible = true;
      _isPaused = false;
      _playerReady = false;
      _isRetrying = false;
      _activeVideoId = null;
      _errorReason = null;
    });
  }

  Future<void> _handleRetry() async {
    if (_isRetrying) return;
    setState(() {
      _isRetrying = true;
    });

    try {
      final refreshedCatalog = await ref
          .read(hymnYoutubeCatalogProvider.notifier)
          .forceRefresh();
      if (!mounted || _stage != _YoutubePanelStage.error) return;

      final refreshedVideoId = refreshedCatalog.videoIdForHymn(
        widget.hymnNumber,
      );
      if (refreshedVideoId == null) {
        _stopAndReset();
        return;
      }
      _startPlayback(refreshedVideoId);
    } finally {
      if (mounted && _isRetrying) {
        setState(() {
          _isRetrying = false;
        });
      }
    }
  }

  void _handleReportBrokenLink(String videoId) {
    final normalizedLang = widget.language.trim().toUpperCase() == 'TL'
        ? 'TL'
        : 'EN';
    final cleanTitle = widget.hymnTitle.trim();
    final baseDescription =
        'Broken YouTube link for Hymn #${widget.hymnNumber} ($cleanTitle, $normalizedLang) — Video ID: $videoId';
    final reason = _errorReason?.trim();
    final prefilledDescription = (reason != null && reason.isNotEmpty)
        ? '$baseDescription (Error: $reason)'
        : baseDescription;

    showReportIssueSheet(
      context,
      reportContext: ReportContext.hymn(
        hymnNumber: widget.hymnNumber,
        isUnnumbered: widget.hymnNumber == null,
        hymnTitle: widget.hymnTitle,
        language: widget.language,
        soundingKey: widget.soundingKey,
        originalKey: widget.originalKey,
        capo: widget.capo,
      ),
      initialCategory: ReportCategory.bug,
      initialDescription: prefilledDescription,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Unnumbered hymns never show the YouTube island or mount any player.
    if (widget.hymnNumber == null) {
      return const SizedBox.shrink();
    }

    final catalogAsync = ref.watch(hymnYoutubeCatalogProvider);
    final catalogVideoId = catalogAsync.asData?.value.videoIdForHymn(
      widget.hymnNumber,
    );

    if (_stage == _YoutubePanelStage.idle) {
      if (catalogVideoId == null) {
        return const SizedBox.shrink();
      }
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: _buildIdleBar(catalogVideoId),
      );
    }

    if (_stage == _YoutubePanelStage.error) {
      final failedVideoId = _activeVideoId ?? catalogVideoId ?? 'unknown';
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: _buildErrorCard(context, failedVideoId),
      );
    }

    // Active (expanded or hidden-while-playing).
    final videoId = _activeVideoId!;
    final playerBuilder = ref.watch(youtubePlayerViewBuilderProvider);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildActiveHeaderRow(),
          // Keep the player mounted and laid out at 16:9 even when hidden so
          // audio continues uninterrupted on Android PlatformView & Web iframe,
          // while taking 0px vertical space when collapsed.
          ClipRect(
            child: Align(
              alignment: Alignment.topCenter,
              heightFactor: _isVideoVisible ? 1.0 : 0.0,
              child: IgnorePointer(
                ignoring: !_isVideoVisible,
                child: ExcludeFocus(
                  excluding: !_isVideoVisible,
                  child: ExcludeSemantics(
                    excluding: !_isVideoVisible,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFF0F1419),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.borderStrong),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(11),
                          child: AspectRatio(
                            aspectRatio: 16 / 9,
                            child: playerBuilder(
                              key: ValueKey(
                                'yt-player-${widget.hymnId}-$videoId-$_playerAttempt',
                              ),
                              videoId: videoId,
                              onReady: _handlePlayerReady,
                              onPausedChanged: _handlePausedChanged,
                              onError: _handlePlayerError,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIdleBar(String videoId) {
    return SizedBox(
      width: double.infinity,
      child: Wrap(
        spacing: 8,
        runSpacing: 6,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          _YoutubePillButton(
            backgroundColor: AppColors.primary,
            borderColor: AppColors.primary,
            foregroundColor: Colors.white,
            leading: const Icon(
              Icons.play_arrow_rounded,
              size: 16,
              color: Colors.white,
            ),
            label: 'Play YouTube',
            onTap: () => _startPlayback(videoId),
          ),
          const Text(
            'Uses mobile data',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveHeaderRow() {
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (_isVideoVisible)
          _YoutubePillButton(
            backgroundColor: AppColors.primary,
            borderColor: AppColors.primary,
            foregroundColor: Colors.white,
            leading: const Icon(
              Icons.visibility_off_outlined,
              size: 15,
              color: Colors.white,
            ),
            label: 'Hide video',
            onTap: _toggleVideoVisibility,
          )
        else
          _YoutubePillButton(
            backgroundColor: AppColors.accentSoft,
            borderColor: AppColors.accent,
            foregroundColor: AppColors.accentText,
            leading: _isPaused
                ? const Icon(
                    Icons.pause_circle_outline,
                    size: 15,
                    color: AppColors.accentText,
                  )
                : Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: AppColors.accent,
                      shape: BoxShape.circle,
                    ),
                  ),
            label: _isPaused ? 'Paused • Show video' : 'Playing • Show video',
            onTap: _toggleVideoVisibility,
          ),
        _YoutubePillButton(
          backgroundColor: AppColors.surface,
          borderColor: AppColors.borderStrong,
          foregroundColor: AppColors.textPrimary,
          leading: const Icon(
            Icons.stop_rounded,
            size: 15,
            color: AppColors.textPrimary,
          ),
          label: 'Stop',
          onTap: _stopAndReset,
        ),
      ],
    );
  }

  Widget _buildErrorCard(BuildContext context, String failedVideoId) {
    final colorScheme = Theme.of(context).colorScheme;
    final detailText = _errorReason != null && _errorReason!.trim().isNotEmpty
        ? 'YouTube playback failed (${_errorReason!.trim()}). Check your internet connection or report this link so we can update it.'
        : 'YouTube playback requires mobile data or Wi-Fi. If you are online and this video fails to load, let us know so we can update the link.';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorScheme.error),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Icon(
                  Icons.error_outline,
                  size: 16,
                  color: colorScheme.error,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Video unavailable or no internet connection',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: colorScheme.onErrorContainer,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            detailText,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 11.5,
              height: 1.4,
              color: colorScheme.onErrorContainer,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _YoutubePillButton(
                backgroundColor: AppColors.primary,
                borderColor: AppColors.primary,
                foregroundColor: Colors.white,
                leading: _isRetrying
                    ? const SizedBox(
                        width: 13,
                        height: 13,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(
                        Icons.refresh_rounded,
                        size: 15,
                        color: Colors.white,
                      ),
                label: 'Retry',
                onTap: _isRetrying ? null : _handleRetry,
              ),
              _YoutubePillButton(
                backgroundColor: AppColors.surface,
                borderColor: colorScheme.error,
                foregroundColor: colorScheme.error,
                leading: Icon(
                  Icons.flag_outlined,
                  size: 14,
                  color: colorScheme.error,
                ),
                label: 'Report broken link',
                onTap: _isRetrying
                    ? null
                    : () => _handleReportBrokenLink(failedVideoId),
              ),
              _YoutubePillButton(
                backgroundColor: AppColors.surface,
                borderColor: AppColors.borderStrong,
                foregroundColor: AppColors.textPrimary,
                leading: const Icon(
                  Icons.stop_rounded,
                  size: 15,
                  color: AppColors.textPrimary,
                ),
                label: 'Stop',
                onTap: _stopAndReset,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _YoutubePillButton extends StatelessWidget {
  final Color backgroundColor;
  final Color borderColor;
  final Color foregroundColor;
  final Widget leading;
  final String label;
  final VoidCallback? onTap;

  const _YoutubePillButton({
    required this.backgroundColor,
    required this.borderColor,
    required this.foregroundColor,
    required this.leading,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              leading,
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: foregroundColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
