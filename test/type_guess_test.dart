// WeartherFit – tests for reading the model's answer. Run: flutter test
import 'package:flutter_test/flutter_test.dart';
import 'package:weartherfit/logic/type_guess.dart';
import 'package:weartherfit/models/clothing_item.dart';

const labels = [
  'Hoodie', 'Jacket', 'Longsleeve', 'Pants', 'Polo', 'Shirt', 'Shorts', 'Sweater', 'T-shirt', //
];

List<double> scores(Map<String, double> s) => [for (final l in labels) s[l] ?? 0];

void main() {
  test('every model type exists in the app', () {
    for (final l in labels) {
      expect(bestGuess(labels, scores({l: 1})), isNotNull, reason: l);
      expect(bestGuess(labels, scores({l: 1}))!.confidence, 1, reason: l);
    }
  });

  test('picks the highest score and its category', () {
    final g = bestGuess(labels, scores({'Shorts': 0.9, 'Pants': 0.1}))!;
    expect(g.type, 'Shorts');
    expect(g.category, ItemCategory.bottom);
    expect(g.isSure, isTrue);
  });

  test('offers the second guess when unsure', () {
    final g = bestGuess(labels, scores({'Polo': 0.45, 'T-shirt': 0.40}))!;
    expect(g.isSure, isFalse);
    expect(g.other!.type, 'T-shirt');
  });

  test('uses the app name for long sleeves', () {
    final g = bestGuess(labels, scores({'Longsleeve': 0.8}))!;
    expect(g.type, 'Long sleeve');
    expect(g.category, ItemCategory.top);
  });

  test('gives no answer if the label file does not match the model', () {
    expect(bestGuess(const ['Polo'], const [0.5, 0.5]), isNull);
  });
}
