import 'dart:convert';

/// Reads a list kept on the phone. An entry that can't be read is left out, and
/// the others stay.
List<T> readSaved<T>(String? raw, T Function(Map<String, dynamic>) make) {
  if (raw == null) return [];
  final Object? list;
  try {
    list = jsonDecode(raw);
  } catch (_) {
    return [];
  }
  final List<T> good = [];
  for (final Object? entry in list is List ? list : const []) {
    try {
      good.add(make(entry as Map<String, dynamic>));
    } catch (_) {
      // Damaged. The next save drops it.
    }
  }
  return good;
}
