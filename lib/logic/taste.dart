// WeartherFit – learns from 👍 and 👎.
//
// Every answer moves some items up or down a little. The reason decides what
// changes: "Too hot" only counts on hot days, "Too tight" also lowers other
// slim clothes, and so on. Older answers slowly fade. Runs fully on the phone.
import 'dart:math' as math;

import '../models/clothing_item.dart';

class Taste {
  final Map<String, ClothingItem> _items;
  final List<FeedbackEntry> _feedback;
  final double feelsLike;
  final DateTime now;

  Taste({
    required List<ClothingItem> closet,
    required List<FeedbackEntry> feedback,
    required this.feelsLike,
    required this.now,
  })  : _items = {for (final i in closet) i.id: i},
        _feedback = feedback;

  bool likedBefore(ClothingItem top, ClothingItem bottom) => _feedback
      .any((f) => f.liked && f.topId == top.id && f.bottomId == bottom.id && !_sameDay(f.date));

  bool rejectedToday(ClothingItem top, ClothingItem bottom) => _feedback
      .any((f) => !f.liked && f.topId == top.id && f.bottomId == bottom.id && _sameDay(f.date));

  /// How much to raise (+) or lower (–) this pair's score.
  double adjust(ClothingItem top, ClothingItem bottom) {
    var total = 0.0;
    for (final f in _feedback) {
      total += _effect(f, top, bottom) * _strength(f);
    }
    return total.clamp(-0.6, 0.2);
  }

  double _effect(FeedbackEntry f, ClothingItem top, ClothingItem bottom) {
    final sameTop = f.topId == top.id;
    final sameBottom = f.bottomId == bottom.id;
    final samePair = sameTop && sameBottom;
    final shared = (sameTop ? 1 : 0) + (sameBottom ? 1 : 0);

    if (f.liked) return samePair ? 0.10 : 0.02 * shared;

    var effect = samePair ? -0.15 : 0.0;
    final then = f.feelsLike;
    for (final reason in f.reasons) {
      switch (reason) {
        case 'Too hot':
          if (then == null || feelsLike >= then - 3) effect -= 0.12 * shared;
        case 'Too cold':
          if (then == null || feelsLike <= then + 3) effect -= 0.12 * shared;
        case 'Itchy fabric':
          effect -= 0.12 * shared;
        case 'Too tight':
          effect -= 0.10 * shared;
          final wasSlim = _items[f.topId]?.fit == 'Slim' || _items[f.bottomId]?.fit == 'Slim';
          if (wasSlim) {
            if (top.fit == 'Slim') effect -= 0.05;
            if (bottom.fit == 'Slim') effect -= 0.05;
          }
        case "Don't like the colors":
          final sameColors = _items[f.topId]?.colorName == top.colorName &&
              _items[f.bottomId]?.colorName == bottom.colorName;
          if (sameColors) effect -= 0.25;
        case 'Wore it recently':
          if (now.difference(f.date).inDays < 7) effect -= 0.12 * shared;
      }
    }
    // Rejected today: show different clothes next, not one half of the same outfit.
    if (_sameDay(f.date)) effect -= 0.08 * shared;
    return effect;
  }

  /// An answer counts half as much after 45 days.
  double _strength(FeedbackEntry f) =>
      math.pow(0.5, math.max(0, now.difference(f.date).inDays) / 45).toDouble();

  bool _sameDay(DateTime d) => d.year == now.year && d.month == now.month && d.day == now.day;
}

/// One line telling the user what their 👎 changed.
String learnedMessage(Set<String> reasons, double? feelsLike) {
  if (reasons.contains('Too hot')) {
    return feelsLike == null
        ? 'Got it. Cooler clothes next.'
        : "Got it. We'll go cooler when it feels like ${feelsLike.round()}°C.";
  }
  if (reasons.contains('Too cold')) return "Got it. We'll go warmer on days like this.";
  if (reasons.contains("Don't like the colors")) return "Got it. We'll avoid that color pair.";
  if (reasons.contains('Too tight')) return "Got it. We'll suggest those less, and roomier fits more.";
  if (reasons.contains('Itchy fabric')) return "Got it. We'll suggest those clothes less.";
  if (reasons.contains('Wore it recently')) return "Got it. We'll rest those for a week.";
  return "Got it. We won't show that pair again today.";
}
