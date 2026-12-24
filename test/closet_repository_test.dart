// WeartherFit – checks that the closet survives an app restart.
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:weartherfit/data/sample_closet.dart';
import 'package:weartherfit/models/clothing_item.dart';
import 'package:weartherfit/state/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('first launch keeps the sample closet', () async {
    final app = AppState();
    await app.load();
    expect(app.closet.length, sampleCloset().length);
  });

  test('closet and feedback come back after a restart', () async {
    final before = AppState();
    final item = before.closet.first
      ..name = 'My real polo'
      ..timesWorn = 4
      ..neverSuggest = true
      ..lastWorn = DateTime(2026, 12, 24, 8, 30);
    before.closet.removeLast();
    before.feedback.add(FeedbackEntry(
      topId: 'a',
      bottomId: 'b',
      liked: false,
      reasons: {'Too hot'},
      feelsLike: 38,
    ));
    await before.save();

    final after = AppState();
    await after.load();
    final loaded = after.closet.first;
    expect(after.closet.length, before.closet.length);
    expect(loaded.name, 'My real polo');
    expect(loaded.category, item.category);
    expect(loaded.color.toARGB32(), item.color.toARGB32());
    expect(loaded.timesWorn, 4);
    expect(loaded.neverSuggest, isTrue);
    expect(loaded.lastWorn, DateTime(2026, 12, 24, 8, 30));
    expect(after.feedback.single.reasons, {'Too hot'});
    expect(after.feedback.single.feelsLike, 38);
  });

  test('after a reset the closet stays empty', () async {
    final app = AppState();
    await app.save();
    await app.resetAll();

    final restarted = AppState();
    await restarted.load();
    expect(restarted.closet, isEmpty);
    expect(restarted.feedback, isEmpty);
  });

  test('unreadable saved data does not stop the app from opening', () async {
    SharedPreferences.setMockInitialValues({'wf_closet_v1': 'not json'});
    final app = AppState();
    await app.load();
    expect(app.closet, isNotEmpty);
  });
}
