/// The camera reports a code for every frame that contains a
/// barcode, so v1 called its lookup once per frame. This gate lets
/// a code through the first time, then suppresses repeats of the
/// same code for a short window, so one physical scan produces
/// exactly one lookup. A different code is always accepted
/// immediately.
///
/// Pure and clock-injectable so tests can drive it without waiting.
/// Ported from Swift v2's `ScanDeduplicator` (2-second window).
class ScanDeduplicator {
  ScanDeduplicator({this.window = const Duration(seconds: 2)});

  final Duration window;

  String? _lastCode;
  DateTime? _lastAcceptedAt;

  bool shouldAccept(String code, {DateTime? at}) {
    final now = at ?? DateTime.now();
    final lastCode = _lastCode;
    final lastAcceptedAt = _lastAcceptedAt;
    if (lastCode != null &&
        lastAcceptedAt != null &&
        lastCode == code &&
        now.difference(lastAcceptedAt) < window) {
      return false;
    }
    _lastCode = code;
    _lastAcceptedAt = now;
    return true;
  }
}
