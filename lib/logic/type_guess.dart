// WeartherFit – turns the model's scores into something the app can use.
import '../models/clothing_item.dart';

/// Below this, the app asks instead of deciding by itself.
const sureEnough = 0.6;

class TypeGuess {
  final String type;
  final ItemCategory category;
  final double confidence; // 0 to 1

  /// The second most likely type, offered when the model isn't sure.
  final TypeGuess? other;
  const TypeGuess(this.type, this.category, this.confidence, {this.other});

  bool get isSure => confidence >= sureEnough;
}

/// The two best guesses, or null if the labels and scores don't match up.
TypeGuess? bestGuess(List<String> labels, List<double> scores) {
  if (labels.isEmpty || labels.length != scores.length) return null;
  final order = List.generate(labels.length, (i) => i)
    ..sort((a, b) => scores[b].compareTo(scores[a]));

  final found = <TypeGuess>[];
  for (final i in order) {
    final type = _appTypes[labels[i]] ?? labels[i];
    final category = _categoryOf(type);
    if (category == null) continue; // a type this app doesn't have
    found.add(TypeGuess(type, category, scores[i]));
    if (found.length == 2) break;
  }
  if (found.isEmpty) return null;
  final best = found.first;
  return TypeGuess(best.type, best.category, best.confidence,
      other: found.length > 1 ? found[1] : null);
}

/// Names that differ between the training data and the app.
const _appTypes = {'Longsleeve': 'Long sleeve'};

ItemCategory? _categoryOf(String type) {
  for (final e in typesByCategory.entries) {
    if (e.value.contains(type)) return e.key;
  }
  return null;
}
