final Map<String, DateTime> _running = {};

/// Runs [work] unless the same work is still going on, so that a second tap
/// doesn't do it twice. After a minute it no longer holds up a new tap, in case
/// the phone never says how the first one ended.
Future<void> once(String name, Future<void> Function() work) async {
  final DateTime now = DateTime.now();
  final DateTime? before = _running[name];
  if (before != null && now.difference(before).inSeconds < 60) return;
  _running[name] = now;
  try {
    await work();
  } finally {
    if (_running[name] == now) _running.remove(name);
  }
}
