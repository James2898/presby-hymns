import 'package:wakelock_plus/wakelock_plus.dart';

/// Best-effort screen wake lock toggle.
///
/// Swallows both synchronous exceptions and rejected futures so unsupported
/// environments (such as iOS Safari, non-HTTPS web contexts, or headless
/// tests) never crash or surface uncaught async errors.
void safeSetWakelock(bool enable) {
  try {
    final future = enable ? WakelockPlus.enable() : WakelockPlus.disable();
    future.catchError((_) {});
  } catch (_) {
    // Ignore unsupported platform/browser wake lock failures.
  }
}
