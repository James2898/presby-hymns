import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:presby_hymns/features/reader/providers/reader_providers.dart';

import 'hymn_youtube_catalog.dart';
import 'youtube_player_adapter.dart';

/// Optional injectable HTTP client for testing [HymnYoutubeRepository].
final youtubeHttpClientProvider = Provider<http.Client?>((ref) => null);

/// Repository managing persistent SharedPreferences cache, ETag revalidation,
/// and Stale-While-Revalidate fetches for `hymn-youtube.json`.
final hymnYoutubeRepositoryProvider = FutureProvider<HymnYoutubeRepository>((
  ref,
) async {
  final client = ref.watch(youtubeHttpClientProvider);
  final prefs = await ref.watch(sharedPreferencesProvider.future);
  final repo = HymnYoutubeRepository(prefs: prefs, client: client);
  if (!ref.mounted) {
    repo.dispose();
    return repo;
  }
  ref.onDispose(repo.dispose);
  return repo;
});

/// App-wide resolved hymnNumber -> YouTube video ID catalog.
class HymnYoutubeCatalogNotifier extends AsyncNotifier<HymnYoutubeCatalog> {
  @override
  Future<HymnYoutubeCatalog> build() async {
    final repo = await ref.watch(hymnYoutubeRepositoryProvider.future);
    final catalog = await repo.loadInitial(
      onRevalidated: (updated) {
        if (ref.mounted) {
          state = AsyncData(updated);
        }
      },
    );
    return catalog ?? const HymnYoutubeCatalog.empty();
  }

  /// Triggers passive background revalidation if the cache is missing (past
  /// cooldown) or stale (>= 6h), without blocking the UI.
  Future<void> ensureFresh() async {
    final repo = await ref.read(hymnYoutubeRepositoryProvider.future);
    if (!ref.mounted) return;
    repo.revalidateInBackgroundIfNeeded(
      onRevalidated: (updated) {
        if (ref.mounted) {
          state = AsyncData(updated);
        }
      },
    );
  }

  /// Forces an immediate conditional GET (`If-None-Match` if ETag cached),
  /// bypassing the 6-hour TTL and passive failure cooldown.
  Future<HymnYoutubeCatalog> forceRefresh() async {
    final repo = await ref.read(hymnYoutubeRepositoryProvider.future);
    final refreshed = await repo.forceRefresh();
    final resolved = refreshed ?? const HymnYoutubeCatalog.empty();
    if (ref.mounted) {
      state = AsyncData(resolved);
    }
    return resolved;
  }
}

final hymnYoutubeCatalogProvider =
    AsyncNotifierProvider<HymnYoutubeCatalogNotifier, HymnYoutubeCatalog>(
      HymnYoutubeCatalogNotifier.new,
    );

/// Injectable player surface builder seam (defaults to `youtube_player_flutter` v11).
final youtubePlayerViewBuilderProvider = Provider<YoutubePlayerViewBuilder>(
  (ref) => buildDefaultYoutubePlayerSurface,
);

/// Initialization timeout before showing the inline playback error card (AC #20).
final youtubeInitTimeoutProvider = Provider<Duration>(
  (ref) => const Duration(seconds: 15),
);
