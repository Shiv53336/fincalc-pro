import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'premium_manager.dart';

class SavedGoal {
  final String id, type;
  final double cost, rate, inflation;
  final int years;
  const SavedGoal(
      {required this.id,
      required this.type,
      required this.cost,
      required this.years,
      required this.rate,
      required this.inflation});

  Map<String, dynamic> toJson() =>
      {'id': id, 'type': type, 'cost': cost, 'years': years, 'rate': rate, 'inflation': inflation};

  factory SavedGoal.fromJson(Map<String, dynamic> j) => SavedGoal(
        id: j['id'] as String,
        type: j['type'] as String,
        cost: (j['cost'] as num).toDouble(),
        years: j['years'] as int,
        rate: (j['rate'] as num).toDouble(),
        inflation: (j['inflation'] as num).toDouble(),
      );
}

/// Goals kept on the phone, newest first. Older versions stored only a count
/// ("goal_count") and lost the goal itself, so that count is not used: anyone
/// who spent the free goal on it gets it back.
class GoalStorage {
  static const _key = 'saved_goals';
  static const int freeLimit = 1;

  static Future<List<SavedGoal>> loadAll() async {
    final raw = (await SharedPreferences.getInstance()).getString(_key);
    if (raw == null) return [];
    try {
      return [for (final e in jsonDecode(raw) as List) SavedGoal.fromJson(e as Map<String, dynamic>)];
    } catch (_) {
      return [];
    }
  }

  static Future<void> _write(List<SavedGoal> goals) async =>
      (await SharedPreferences.getInstance()).setString(_key, jsonEncode([for (final g in goals) g.toJson()]));

  static bool canSave(int saved) => PremiumManager.isPremium || saved < freeLimit;

  /// Returns false when the free goal is used up.
  static Future<bool> save(SavedGoal goal) async {
    final all = await loadAll();
    if (!canSave(all.length)) return false;
    await _write([goal, ...all]);
    return true;
  }

  static Future<void> delete(String id) async =>
      _write([for (final g in await loadAll()) if (g.id != id) g]);
}
