import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

const String kFallbackYoutubeLinksUrl =
    'https://james2898.github.io/presby-hymns/hymn-youtube.json';

const String kDefaultYoutubeLinksUrl = String.fromEnvironment(
  'YOUTUBE_LINKS_URL',
  defaultValue: kFallbackYoutubeLinksUrl,
);

const String kYoutubePlaceholderVideoId = 'ZC6dN8cN52s';

const Duration kYoutubeLinksCacheTtl = Duration(hours: 6);
const Duration kYoutubeLinksRequestTimeout = Duration(seconds: 8);
const Duration kYoutubeLinksFailureCooldown = Duration(seconds: 60);

final RegExp _positiveIntKeyPattern = RegExp(r'^[1-9]\d*$');
final RegExp _youtubeVideoIdPattern = RegExp(r'^[A-Za-z0-9_-]{11}$');

/// Immutable hymnNumber -> 11-char YouTube video ID mapping parsed from remote JSON.
class HymnYoutubeCatalog {
  final Map<int, String> links;

  HymnYoutubeCatalog(Map<int, String> links) : links = Map.unmodifiable(links);

  const HymnYoutubeCatalog.empty() : links = const {};

  String? videoIdForHymn(int? hymnNumber) {
    if (hymnNumber == null || hymnNumber <= 0) return null;
    return links[hymnNumber];
  }

  /// Validates [videoId] against YouTube's 11-char ID format and excludes placeholder IDs.
  static bool isValidVideoId(String? videoId) {
    if (videoId == null) return false;
    final trimmed = videoId.trim();
    if (trimmed == kYoutubePlaceholderVideoId) return false;
    return _youtubeVideoIdPattern.hasMatch(trimmed);
  }

  /// Defensively parses remote `hymn-youtube.json` payload.
  ///
  /// Returns `null` if top-level JSON is malformed or missing a `links` map.
  /// Individual malformed, non-positive, or placeholder entries are ignored safely.
  static HymnYoutubeCatalog? tryParseJson(String rawJson) {
    if (rawJson.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! Map<String, dynamic>) return null;
      final rawLinks = decoded['links'];
      if (rawLinks is! Map) return null;

      final parsed = <int, String>{};
      for (final entry in rawLinks.entries) {
        final rawKey = entry.key;
        final rawValue = entry.value;
        if (rawKey is! String || rawValue is! String) continue;

        final key = rawKey.trim();
        if (!_positiveIntKeyPattern.hasMatch(key)) continue;
        final hymnNumber = int.tryParse(key);
        if (hymnNumber == null || hymnNumber <= 0) continue;

        final videoId = rawValue.trim();
        if (!isValidVideoId(videoId)) continue;

        parsed[hymnNumber] = videoId;
      }

      return HymnYoutubeCatalog(parsed);
    } catch (_) {
      return null;
    }
  }
}

/// Stale-While-Revalidate + HTTP ETag repository for `hymn-youtube.json`.
class HymnYoutubeRepository {
  static const String prefsPayloadKey = 'youtube.links.payload';
  static const String prefsEtagKey = 'youtube.links.etag';
  static const String prefsFetchedAtMsKey = 'youtube.links.fetchedAtMs';

  final SharedPreferences _prefs;
  final String _rawEndpoint;
  final http.Client _client;
  final bool _ownsClient;
  final Duration cacheTtl;
  final Duration requestTimeout;
  final Duration failureCooldown;
  final DateTime Function() _clock;

  Future<HymnYoutubeCatalog?>? _inFlightPassive;
  Future<HymnYoutubeCatalog?>? _inFlightForce;
  DateTime? _lastPassiveFailureAt;
  String? _lastParsedRaw;
  HymnYoutubeCatalog? _lastParsedCatalog;
  bool _disposed = false;

  HymnYoutubeRepository({
    required SharedPreferences prefs,
    String endpointUrl = kDefaultYoutubeLinksUrl,
    http.Client? client,
    this.cacheTtl = kYoutubeLinksCacheTtl,
    this.requestTimeout = kYoutubeLinksRequestTimeout,
    this.failureCooldown = kYoutubeLinksFailureCooldown,
    DateTime Function()? clock,
  }) : _prefs = prefs,
       _rawEndpoint = endpointUrl.trim().isEmpty
           ? kFallbackYoutubeLinksUrl
           : endpointUrl.trim(),
       _client = client ?? http.Client(),
       _ownsClient = client == null,
       _clock = clock ?? DateTime.now;

  Uri? get endpointUri {
    final parsed = Uri.tryParse(_rawEndpoint);
    if (parsed == null) return null;
    if ((parsed.scheme != 'http' && parsed.scheme != 'https') ||
        parsed.host.isEmpty) {
      return null;
    }
    return parsed;
  }

  /// Reads and validates the last cached catalog from [SharedPreferences].
  ///
  /// Memoizes the last parsed raw string so repeated checks across hymn
  /// navigation do not re-run `jsonDecode` when the stored payload is unchanged.
  HymnYoutubeCatalog? readCachedCatalog() {
    final raw = _prefs.getString(prefsPayloadKey);
    if (raw == null) {
      _lastParsedRaw = null;
      _lastParsedCatalog = null;
      return null;
    }
    if (raw == _lastParsedRaw) {
      return _lastParsedCatalog;
    }
    final parsed = HymnYoutubeCatalog.tryParseJson(raw);
    _lastParsedRaw = raw;
    _lastParsedCatalog = parsed;
    return parsed;
  }

  String? readCachedEtag() {
    final etag = _prefs.getString(prefsEtagKey)?.trim();
    if (etag == null || etag.isEmpty) return null;
    return etag;
  }

  DateTime? readFetchedAtUtc() {
    final ms = _prefs.getInt(prefsFetchedAtMsKey);
    if (ms == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
  }

  bool _isTimestampWithinTtl() {
    final fetchedAtMs = _prefs.getInt(prefsFetchedAtMsKey);
    if (fetchedAtMs == null) return false;
    final nowMs = _clock().toUtc().millisecondsSinceEpoch;
    final ageMs = nowMs - fetchedAtMs;
    return ageMs >= 0 && ageMs < cacheTtl.inMilliseconds;
  }

  bool isCacheFresh() {
    if (!_isTimestampWithinTtl()) return false;
    return readCachedCatalog() != null;
  }

  bool _isInPassiveCooldown() {
    final lastFailure = _lastPassiveFailureAt;
    if (lastFailure == null) return false;
    final elapsed = _clock().toUtc().difference(lastFailure);
    return !elapsed.isNegative && elapsed < failureCooldown;
  }

  /// Loads the hymn YouTube catalog following Stale-While-Revalidate semantics:
  /// - Fresh cache (< 6h): returns immediately with zero network requests.
  /// - Stale cache (>= 6h): returns cached catalog immediately and triggers
  ///   deduplicated background revalidation (calling [onRevalidated] on HTTP 200).
  /// - No cache (cold start): awaits an initial GET (respecting failure cooldown)
  ///   and fails silently on error/offline/timeout.
  Future<HymnYoutubeCatalog?> loadInitial({
    void Function(HymnYoutubeCatalog catalog)? onRevalidated,
  }) async {
    final cached = readCachedCatalog();
    if (cached != null) {
      if (!_isTimestampWithinTtl()) {
        unawaited(
          _revalidatePassive().then((updated) {
            if (updated != null && !_disposed) {
              onRevalidated?.call(updated);
            }
          }),
        );
      }
      return cached;
    }

    if (_isInPassiveCooldown()) {
      return null;
    }

    return _revalidatePassive();
  }

  /// Triggers a non-blocking revalidation check when navigating between hymns,
  /// if cache is missing (past cooldown) or stale (age >= 6h).
  void revalidateInBackgroundIfNeeded({
    void Function(HymnYoutubeCatalog catalog)? onRevalidated,
  }) {
    if (_disposed || isCacheFresh() || _isInPassiveCooldown()) return;
    unawaited(
      _revalidatePassive().then((updated) {
        if (updated != null && !_disposed) {
          onRevalidated?.call(updated);
        }
      }),
    );
  }

  /// Bypasses both the 6h cache TTL and passive failure cooldown and immediately
  /// runs a conditional GET (`If-None-Match` if ETag is stored).
  Future<HymnYoutubeCatalog?> forceRefresh() {
    if (_disposed) return Future.value(readCachedCatalog());
    final existing = _inFlightForce;
    if (existing != null) return existing;

    final future = _executeNetworkFetch(force: true);
    _inFlightForce = future;
    future.whenComplete(() {
      if (identical(_inFlightForce, future)) {
        _inFlightForce = null;
      }
    });
    return future;
  }

  Future<HymnYoutubeCatalog?> _revalidatePassive() {
    if (_disposed) return Future.value(readCachedCatalog());
    final existing = _inFlightPassive;
    if (existing != null) return existing;
    if (_isInPassiveCooldown()) return Future.value(null);

    final future = _executeNetworkFetch(force: false);
    _inFlightPassive = future;
    future.whenComplete(() {
      if (identical(_inFlightPassive, future)) {
        _inFlightPassive = null;
      }
    });
    return future;
  }

  Future<HymnYoutubeCatalog?> _executeNetworkFetch({
    required bool force,
  }) async {
    final uri = endpointUri;
    final existingCache = readCachedCatalog();
    if (uri == null) {
      if (!force) {
        _lastPassiveFailureAt = _clock().toUtc();
      }
      return force ? existingCache : null;
    }

    final cachedEtag = readCachedEtag();
    final headers = <String, String>{
      'Accept': 'application/json',
      if (existingCache != null && cachedEtag != null)
        'If-None-Match': cachedEtag,
    };

    try {
      final response = await _client
          .get(uri, headers: headers)
          .timeout(requestTimeout);
      if (_disposed) return existingCache;

      final nowMs = _clock().toUtc().millisecondsSinceEpoch;
      final responseEtag = response.headers['etag']?.trim();

      if (response.statusCode == 304) {
        if (existingCache == null) {
          if (!force) {
            _lastPassiveFailureAt = _clock().toUtc();
          }
          return null;
        }
        _lastPassiveFailureAt = null;
        if (responseEtag != null && responseEtag.isNotEmpty) {
          await _prefs.setString(prefsEtagKey, responseEtag);
        }
        await _prefs.setInt(prefsFetchedAtMsKey, nowMs);
        return existingCache;
      }

      if (response.statusCode == 200) {
        final parsed = HymnYoutubeCatalog.tryParseJson(response.body);
        if (parsed == null) {
          if (!force) {
            _lastPassiveFailureAt = _clock().toUtc();
          }
          return force ? existingCache : null;
        }

        _lastPassiveFailureAt = null;
        _lastParsedRaw = response.body;
        _lastParsedCatalog = parsed;
        await _prefs.setString(prefsPayloadKey, response.body);
        if (responseEtag != null && responseEtag.isNotEmpty) {
          await _prefs.setString(prefsEtagKey, responseEtag);
        } else {
          await _prefs.remove(prefsEtagKey);
        }
        await _prefs.setInt(prefsFetchedAtMsKey, nowMs);
        return parsed;
      }

      if (!force) {
        _lastPassiveFailureAt = _clock().toUtc();
      }
      return force ? existingCache : null;
    } on TimeoutException {
      if (!force) {
        _lastPassiveFailureAt = _clock().toUtc();
      }
      return force ? existingCache : null;
    } on http.ClientException {
      if (!force) {
        _lastPassiveFailureAt = _clock().toUtc();
      }
      return force ? existingCache : null;
    } catch (_) {
      if (!force) {
        _lastPassiveFailureAt = _clock().toUtc();
      }
      return force ? existingCache : null;
    }
  }

  void dispose() {
    _disposed = true;
    if (_ownsClient) {
      _client.close();
    }
  }
}
