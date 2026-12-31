import 'package:flutter_test/flutter_test.dart';
import 'package:sketch_chaos/data/bot_art_library.dart';
import 'package:sketch_chaos/data/word_packs.dart';
import 'package:sketch_chaos/main.dart';
import 'package:sketch_chaos/models/draw_action.dart';

void main() {
  test('Levenshtein close guess detection works', () {
    expect(isCloseGuess('roket', 'rocket'), isTrue);
    expect(isCloseGuess('piza', 'pizza'), isTrue);
    expect(isCloseGuess('rocket', 'rocket'), isFalse);
    expect(isCloseGuess('banana', 'rocket'), isFalse);
  });

  test('Word masking reveals only requested letters', () {
    expect(maskWord('rocket', {0, 3}), 'R _ _ K _ _');
    expect(maskWord('ice cream', {0}), 'I _ _   _ _ _ _ _');
  });

  test('DrawAction JSON round-trip preserves fields', () {
    final a = DrawAction(
      id: 't1',
      tool: DrawToolType.neon,
      color: 0xFFFF5C77,
      size: 12.5,
      opacity: 0.9,
      symmetry: SymmetryMode.radial6,
      filled: true,
      seed: 42,
      stampIndex: 3,
      points: const [DrawPoint(0.2, 0.3, p: 0.8), DrawPoint(0.7, 0.8, p: 0.6)],
    );
    final b = DrawAction.fromJson(a.toJson());
    expect(b.tool, DrawToolType.neon);
    expect(b.symmetry, SymmetryMode.radial6);
    expect(b.filled, isTrue);
    expect(b.points.length, 2);
  });

  test('BotArtLibrary blueprints are valid normalized actions', () {
    expect(BotArtLibrary.supportedWords.length, greaterThanOrEqualTo(20));
    for (final w in BotArtLibrary.supportedWords) {
      final actions = BotArtLibrary.actionsForWord(w);
      expect(actions, isNotEmpty, reason: 'No strokes for $w');
      for (final a in actions) {
        expect(a.points, isNotEmpty);
      }
    }
  });

  testWidgets('SketchChaosApp renders HomeScreen', (tester) async {
    await tester.pumpWidget(const SketchChaosApp());
    await tester.pump();
    expect(find.text('SketchChaos'), findsOneWidget);
    expect(find.text('Online & Free LAN Party'), findsOneWidget);
    expect(find.text('Play Now vs Smart Bots'), findsOneWidget);
  });
}
