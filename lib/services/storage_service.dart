import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/interview_model.dart';

/// Saves generated kits on the phone as a list of JSON strings.
class StorageService {
  static const String _key = 'saved_kits';

  Future<List<InterviewKit>> loadKits() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_key) ?? [];
    final kits = <InterviewKit>[];
    for (final item in raw) {
      try {
        kits.add(
          InterviewKit.fromJson(jsonDecode(item) as Map<String, dynamic>),
        );
      } catch (_) {
        // skip corrupted entries instead of crashing
      }
    }
    return kits;
  }

  Future<void> saveKit(InterviewKit kit) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = List<String>.from(prefs.getStringList(_key) ?? []);
    raw.insert(0, jsonEncode(kit.toJson())); // newest first
    await prefs.setStringList(_key, raw);
  }

  Future<void> deleteKit(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final kits = await loadKits();
    kits.removeWhere((k) => k.id == id);
    await prefs.setStringList(
      _key,
      kits.map((k) => jsonEncode(k.toJson())).toList(),
    );
  }
}
