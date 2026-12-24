// WeartherFit – saves the closet and feedback on the phone.
//
// This is the ONLY file that knows how the closet is stored. Screens talk to
// AppState, and AppState talks to this. To move to SQLite or the cloud later,
// replace this file and keep the same four methods.
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/clothing_item.dart';

class ClosetRepository {
  static const _closetKey = 'wf_closet_v1';
  static const _feedbackKey = 'wf_feedback_v1';

  /// The saved closet, or null if nothing was ever saved (first launch).
  /// An empty list means the user really has no clothes saved.
  Future<List<ClothingItem>?> loadCloset() =>
      _loadList(_closetKey, ClothingItem.fromJson);

  Future<List<FeedbackEntry>?> loadFeedback() =>
      _loadList(_feedbackKey, FeedbackEntry.fromJson);

  Future<void> saveCloset(List<ClothingItem> items) =>
      _saveList(_closetKey, [for (final i in items) i.toJson()]);

  Future<void> saveFeedback(List<FeedbackEntry> entries) =>
      _saveList(_feedbackKey, [for (final e in entries) e.toJson()]);

  Future<List<T>?> _loadList<T>(
    String key,
    T Function(Map<String, dynamic>) fromJson,
  ) async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(key);
    if (raw == null) return null;
    try {
      return [
        for (final e in jsonDecode(raw) as List) fromJson(e as Map<String, dynamic>),
      ];
    } catch (e) {
      // Unreadable data: keep a copy so it isn't lost, and let the app open.
      debugPrint('Could not read $key: $e');
      await p.setString('${key}_unreadable', raw);
      return null;
    }
  }

  Future<void> _saveList(String key, List<Map<String, dynamic>> list) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(key, jsonEncode(list));
  }
}
