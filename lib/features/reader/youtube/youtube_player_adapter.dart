import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';

/// Builder seam for embedding a 16:9 YouTube player widget.
///
/// Defaults to [buildDefaultYoutubePlayerSurface] in production and can be
/// overridden in widget tests via `youtubePlayerViewBuilderProvider`.
typedef YoutubePlayerViewBuilder = Widget Function({
  required Key key,
  required String videoId,
  required VoidCallback onReady,
  required ValueChanged<bool> onPausedChanged,
  required ValueChanged<String> onError,
});

Widget buildDefaultYoutubePlayerSurface({
  required Key key,
  required String videoId,
  required VoidCallback onReady,
  required ValueChanged<bool> onPausedChanged,
  required ValueChanged<String> onError,
}) {
  return _DefaultYoutubePlayerSurface(
    key: key,
    videoId: videoId,
    onReady: onReady,
    onPausedChanged: onPausedChanged,
    onError: onError,
  );
}

class _DefaultYoutubePlayerSurface extends StatefulWidget {
  final String videoId;
  final VoidCallback onReady;
  final ValueChanged<bool> onPausedChanged;
  final ValueChanged<String> onError;

  const _DefaultYoutubePlayerSurface({
    super.key,
    required this.videoId,
    required this.onReady,
    required this.onPausedChanged,
    required this.onError,
  });

  @override
  State<_DefaultYoutubePlayerSurface> createState() =>
      _DefaultYoutubePlayerSurfaceState();
}

class _DefaultYoutubePlayerSurfaceState
    extends State<_DefaultYoutubePlayerSurface> {
  late final YoutubePlayerController _controller;
  StreamSubscription<YoutubePlayerValue>? _valueSub;
  bool _reportedReady = false;
  bool _reportedError = false;
  bool _lastPaused = false;

  @override
  void initState() {
    super.initState();
    _controller = YoutubePlayerController.fromVideoId(
      videoId: widget.videoId,
      autoPlay: true,
      params: const YoutubePlayerParams(
        showControls: true,
        showFullscreenButton: false,
        strictRelatedVideos: true,
        // Use standard youtube.com embed to avoid youtube-nocookie.com SABR Error 5 drops.
        privacyEnhancedMode: false,
        playsInline: true,
      ),
      onLoadError: (loadError) {
        final reason = loadError.description.trim().isEmpty
            ? 'Load error (${loadError.code})'
            : '${loadError.description.trim()} (${loadError.code})';
        _reportErrorOnce(reason);
      },
    );

    _valueSub = _controller.stream.listen(_onValueChanged);
  }

  void _onValueChanged(YoutubePlayerValue value) {
    if (!mounted) return;

    if (!_reportedReady &&
        (value.isReady ||
            value.playerState == PlayerState.playing ||
            value.playerState == PlayerState.buffering ||
            value.playerState == PlayerState.paused ||
            value.playerState == PlayerState.cued)) {
      _reportedReady = true;
      widget.onReady();
    }

    if (value.hasError) {
      _reportErrorOnce(_describeYoutubeError(value.error));
      return;
    }

    if (value.loadError != null) {
      final loadError = value.loadError!;
      final reason = loadError.description.trim().isEmpty
          ? 'Load error (${loadError.code})'
          : '${loadError.description.trim()} (${loadError.code})';
      _reportErrorOnce(reason);
      return;
    }

    final isPaused =
        value.playerState == PlayerState.paused ||
        value.playerState == PlayerState.ended;
    final isPlayingOrBuffering =
        value.playerState == PlayerState.playing ||
        value.playerState == PlayerState.buffering;

    if (isPaused && !_lastPaused) {
      _lastPaused = true;
      widget.onPausedChanged(true);
    } else if (isPlayingOrBuffering && _lastPaused) {
      _lastPaused = false;
      widget.onPausedChanged(false);
    }
  }

  void _reportErrorOnce(String reason) {
    if (_reportedError || !mounted) return;
    _reportedError = true;
    widget.onError(reason);
  }

  static String _describeYoutubeError(YoutubeError error) {
    return switch (error) {
      YoutubeError.invalidParam => 'Invalid video ID (code ${error.code})',
      YoutubeError.html5Error => 'HTML5 playback error (code ${error.code})',
      YoutubeError.videoNotFound =>
        'Video unavailable or private (code ${error.code})',
      YoutubeError.notEmbeddable =>
        'Embedding disabled by uploader (code ${error.code})',
      YoutubeError.missingClientIdentity =>
        'Player client identity rejected (code ${error.code})',
      YoutubeError.unknown => 'Unknown playback error (code ${error.code})',
      YoutubeError.none => '',
    };
  }

  @override
  void dispose() {
    _valueSub?.cancel();
    try {
      _controller.stopVideo();
    } catch (_) {
      // Safe best-effort stop before teardown.
    }
    try {
      _controller.close();
    } catch (_) {
      // Safe best-effort close on teardown.
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return YoutubePlayer(
      controller: _controller,
      aspectRatio: 16 / 9,
      backgroundColor: const Color(0xFF0F1419),
      keepAlive: true,
      autoPlayWhenVisible: false,
      autoFullScreen: false,
      enableFullScreenOnVerticalDrag: false,
      // On Web, YouTube's native iframe controls honor `showFullscreenButton: false`.
      // On mobile, youtube_player_flutter's default overlay renders FullscreenButton
      // unconditionally, so we provide a minimal inline overlay without fullscreen.
      builder: kIsWeb
          ? null
          : (context, player, controller) =>
                InlineMobileControls(player: player, controller: controller),
    );
  }
}

/// Minimal inline Flutter controls for Android/iOS without any fullscreen button.
@visibleForTesting
class InlineMobileControls extends StatefulWidget {
  final Widget player;
  final YoutubePlayerController controller;

  const InlineMobileControls({
    super.key,
    required this.player,
    required this.controller,
  });

  @override
  State<InlineMobileControls> createState() => _InlineMobileControlsState();
}

class _InlineMobileControlsState extends State<InlineMobileControls> {
  bool _controlsVisible = true;
  Timer? _autoHideTimer;
  StreamSubscription<YoutubePlayerValue>? _valueSub;
  StreamSubscription<YoutubeVideoState>? _videoStateSub;
  PlayerState _playerState = PlayerState.unknown;
  double _positionSeconds = 0;
  double _durationSeconds = 0;
  bool _isScrubbing = false;

  @override
  void initState() {
    super.initState();
    _playerState = widget.controller.playerState;
    _positionSeconds = widget.controller.currentTime;
    _durationSeconds = widget.controller.duration;
    if (_playerState == PlayerState.playing) {
      _scheduleAutoHide();
    }

    _valueSub = widget.controller.stream.listen((value) {
      if (!mounted) return;
      final previousState = _playerState;
      final nextState = value.playerState;
      final durationSec = value.metaData.duration.inMilliseconds / 1000.0;
      final nextDuration = durationSec > 0 ? durationSec : _durationSeconds;

      var nextVisible = _controlsVisible;
      if (nextState == PlayerState.paused ||
          nextState == PlayerState.ended ||
          nextState == PlayerState.buffering) {
        nextVisible = true;
        _autoHideTimer?.cancel();
      } else if (nextState == PlayerState.playing &&
          previousState != PlayerState.playing) {
        _scheduleAutoHide();
      }

      if (nextState == _playerState &&
          nextDuration == _durationSeconds &&
          nextVisible == _controlsVisible) {
        return;
      }

      setState(() {
        _playerState = nextState;
        _durationSeconds = nextDuration;
        _controlsVisible = nextVisible;
      });
    });

    _videoStateSub = widget.controller.videoStateStream.listen((videoState) {
      if (!mounted || _isScrubbing) return;
      final posSec = videoState.position.inMilliseconds / 1000.0;
      final durSec = widget.controller.duration;
      if ((posSec - _positionSeconds).abs() >= 0.4 ||
          (durSec > 0 && durSec != _durationSeconds)) {
        setState(() {
          _positionSeconds = posSec;
          if (durSec > 0) _durationSeconds = durSec;
        });
      }
    });
  }

  void _scheduleAutoHide() {
    _autoHideTimer?.cancel();
    _autoHideTimer = Timer(const Duration(seconds: 3), () {
      if (mounted && _playerState == PlayerState.playing && !_isScrubbing) {
        setState(() => _controlsVisible = false);
      }
    });
  }

  void _toggleControls() {
    setState(() => _controlsVisible = !_controlsVisible);
    if (_controlsVisible && _playerState == PlayerState.playing) {
      _scheduleAutoHide();
    } else {
      _autoHideTimer?.cancel();
    }
  }

  void _togglePlayPause() {
    if (_playerState == PlayerState.playing) {
      widget.controller.pauseVideo();
    } else {
      widget.controller.playVideo();
      _scheduleAutoHide();
    }
  }

  String _formatTime(double seconds) {
    final total = seconds.isFinite && seconds > 0 ? seconds.floor() : 0;
    final mins = total ~/ 60;
    final secs = total % 60;
    return '$mins:${secs.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _autoHideTimer?.cancel();
    _valueSub?.cancel();
    _videoStateSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isPlaying = _playerState == PlayerState.playing;
    final isBuffering =
        _playerState == PlayerState.buffering ||
        _playerState == PlayerState.unknown ||
        _playerState == PlayerState.unStarted;
    final maxDuration = _durationSeconds > 0 ? _durationSeconds : 1.0;
    final clampedPos = _positionSeconds.clamp(0.0, maxDuration);

    return Stack(
      fit: StackFit.expand,
      children: [
        widget.player,
        // Placed above `widget.player` so youtube_player_flutter's internal
        // `_ControlsLayer` GestureDetector cannot win taps in the gesture arena,
        // and below `AnimatedOpacity` so visible controls handle their own taps.
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _toggleControls,
          ),
        ),
        AnimatedOpacity(
          duration: const Duration(milliseconds: 200),
          opacity: _controlsVisible ? 1.0 : 0.0,
          child: IgnorePointer(
            ignoring: !_controlsVisible,
            child: Stack(
              fit: StackFit.expand,
              children: [
                // IgnorePointer prevents BoxDecoration.hitTestSelf from eating
                // empty-area taps that should toggle controls off.
                const IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0x33000000),
                          Color(0x14000000),
                          Color(0xB3000000),
                        ],
                      ),
                    ),
                  ),
                ),
                Center(
                  child: isBuffering
                      ? const SizedBox(
                          width: 36,
                          height: 36,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : Material(
                          color: Colors.black54,
                          shape: const CircleBorder(),
                          child: IconButton(
                            iconSize: 36,
                            color: Colors.white,
                            tooltip: isPlaying ? 'Pause' : 'Play',
                            icon: Icon(
                              isPlaying
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                            ),
                            onPressed: _togglePlayPause,
                          ),
                        ),
                ),
                Positioned(
                  left: 10,
                  right: 10,
                  bottom: 4,
                  child: Row(
                    children: [
                      Text(
                        _formatTime(clampedPos),
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                      Expanded(
                        child: SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            trackHeight: 3,
                            thumbShape: const RoundSliderThumbShape(
                              enabledThumbRadius: 6,
                            ),
                            overlayShape: const RoundSliderOverlayShape(
                              overlayRadius: 12,
                            ),
                            activeTrackColor: const Color(0xFFC29B48),
                            inactiveTrackColor: Colors.white30,
                            thumbColor: Colors.white,
                          ),
                          child: Slider(
                            value: clampedPos,
                            max: maxDuration,
                            onChangeStart: (_) {
                              _autoHideTimer?.cancel();
                              setState(() => _isScrubbing = true);
                            },
                            onChanged: (val) {
                              setState(() => _positionSeconds = val);
                            },
                            onChangeEnd: (val) {
                              setState(() => _isScrubbing = false);
                              widget.controller.seekTo(
                                seconds: val,
                                allowSeekAhead: true,
                              );
                              if (isPlaying) _scheduleAutoHide();
                            },
                          ),
                        ),
                      ),
                      Text(
                        _formatTime(_durationSeconds),
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
