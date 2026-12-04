import 'package:shared_preferences/shared_preferences.dart';
import 'package:wordshift/core/models/word_pair.dart';
import 'package:wordshift/core/storage/game_store.dart';
import 'package:wordshift/features/game/game_controller.dart';

/// The shortest FIRE → SOUR ladder plus one word that is not in the list, which
/// is enough for every rule the MVP has. Kept small so a failure points at a
/// rule rather than at the word list.
const Set<String> fixtureWords = <String>{
  'FIRE',
  'TIRE',
  'TORE',
  'TORR',
  'TOUR',
  'SOUR',
};

/// A fresh round on a clean in-memory store.
///
/// `SharedPreferences` is mocked, so the suite never touches a device and one
/// test cannot see another test's saved round.
Future<GameController> startFixtureRound({
  List<String> names = const <String>['', ''],
  int starter = 1,
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  return GameController.start(
    store: GameStore(),
    wordList: fixtureWords,
    pair: const WordPair('FIRE', 'SOUR'),
    names: names,
    starter: starter,
  );
}

/// Plays one move the way a player does: select each tile that differs, then
/// type the replacement letter. Submission is the caller's step, so a test can
/// assert on the draft before it becomes a rung.
void play(GameController controller, String word) {
  final String current = controller.ladder.last.word;
  for (int i = 0; i < current.length; i++) {
    if (current[i] != word[i]) {
      controller.selectTile(i);
      controller.typeLetter(word[i]);
    }
  }
}
