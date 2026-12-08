import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/theme/app_theme.dart';
import 'package:quiz_arena/core/theme/quiz_colors.dart';
import 'package:quiz_arena/core/widgets/tinted_icon_badge.dart';
import 'package:quiz_arena/data/models/answer_record.dart';
import 'package:quiz_arena/data/models/difficulty.dart';
import 'package:quiz_arena/data/models/game_mode.dart';
import 'package:quiz_arena/data/models/match_result.dart';
import 'package:quiz_arena/data/models/question.dart';
import 'package:quiz_arena/features/leaderboard/widgets/match_history_list.dart';
import 'package:quiz_arena/features/leaderboard/widgets/match_history_tile.dart';

final _now = DateTime(2026, 12, 10, 12);

AnswerRecord _answer(int i, {required bool correct}) => AnswerRecord(
  question: Question(
    id: 'q$i',
    category: 'History',
    difficulty: Difficulty.hard,
    text: 'Question $i',
    correctAnswer: 'A',
    incorrectAnswers: const ['B', 'C', 'D'],
  ),
  chosenAnswer: correct ? 'A' : 'B',
  isCorrect: correct,
  timeTaken: const Duration(seconds: 3),
  pointsEarned: correct ? 100 : 0,
);

/// A match with 4 of 5 answers right, played [daysAgo] days before [_now].
MatchResult _match({
  String id = 'm1',
  GameMode mode = GameMode.solo,
  String category = 'History',
  int daysAgo = 0,
  List<PlayerScore> playerScores = const [],
}) => MatchResult(
  id: id,
  mode: mode,
  category: category,
  difficulty: Difficulty.hard,
  playedAt: _now.subtract(Duration(days: daysAgo)),
  totalScore: 400,
  answers: [for (var i = 0; i < 5; i++) _answer(i, correct: i != 2)],
  playerScores: playerScores,
);

Widget _wrap(Widget child, {ThemeData? theme}) => MaterialApp(
  theme: theme ?? AppTheme.light,
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

void main() {
  group('MatchHistoryTile', () {
    testWidgets('shows category, mode, difficulty, date, score and correct '
        'answers', (tester) async {
      await tester.pumpWidget(
        _wrap(MatchHistoryTile(match: _match(daysAgo: 2), now: _now)),
      );

      expect(find.text('History'), findsOneWidget);
      expect(find.text('Solo · Hard · 2 days ago'), findsOneWidget);
      expect(find.text('400 pts'), findsOneWidget);
      expect(find.text('4/5 correct'), findsOneWidget);
    });

    testWidgets('pass & play matches show the number of players', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          MatchHistoryTile(
            match: _match(
              mode: GameMode.passAndPlay,
              playerScores: const [
                PlayerScore(name: 'A', score: 300),
                PlayerScore(name: 'B', score: 200),
                PlayerScore(name: 'C', score: 100),
              ],
            ),
            now: _now,
          ),
        ),
      );

      expect(
        find.text('Pass & Play · Hard · 3 players · Today'),
        findsOneWidget,
      );
    });

    testWidgets('uses the mode icon and the same accent as Home', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          MatchHistoryTile(
            match: _match(mode: GameMode.customPack),
            now: _now,
          ),
        ),
      );

      final accents = AppTheme.light.extension<QuizColors>()!.categoryAccents;
      final badge = tester.widget<TintedIconBadge>(
        find.byType(TintedIconBadge),
      );
      expect(badge.icon, Icons.collections_bookmark_rounded);
      expect(badge.color, accents[GameMode.customPack.index]);
    });

    testWidgets('is only tappable when onTap is set', (tester) async {
      await tester.pumpWidget(
        _wrap(MatchHistoryTile(match: _match(), now: _now)),
      );
      expect(find.byIcon(Icons.chevron_right_rounded), findsNothing);
      expect(tester.widget<InkWell>(find.byType(InkWell)).onTap, isNull);

      var taps = 0;
      await tester.pumpWidget(
        _wrap(
          MatchHistoryTile(match: _match(), now: _now, onTap: () => taps++),
        ),
      );
      await tester.tap(find.byType(MatchHistoryTile));

      expect(taps, 1);
      expect(find.byIcon(Icons.chevron_right_rounded), findsOneWidget);
    });

    testWidgets('reads as one sentence for screen readers', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        _wrap(MatchHistoryTile(match: _match(), now: _now)),
      );

      expect(
        find.bySemanticsLabel(
          'History. Solo · Hard · Today. 400 points, 4/5 correct.',
        ),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('screen readers can activate a tappable tile', (tester) async {
      final handle = tester.ensureSemantics();
      var taps = 0;
      await tester.pumpWidget(
        _wrap(
          MatchHistoryTile(match: _match(), now: _now, onTap: () => taps++),
        ),
      );

      expect(
        tester.getSemantics(find.byType(MatchHistoryTile)),
        isSemantics(isButton: true, hasTapAction: true),
      );
      tester.semantics.tap(find.semantics.byLabel(RegExp(r'^History\.')));
      expect(taps, 1);
      handle.dispose();
    });

    testWidgets('long category names do not overflow a narrow phone', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _wrap(
          MatchHistoryTile(
            match: _match(
              mode: GameMode.passAndPlay,
              category: 'Entertainment: Japanese Anime & Manga',
              playerScores: const [
                PlayerScore(name: 'A', score: 1),
                PlayerScore(name: 'B', score: 2),
              ],
            ),
            now: _now,
            onTap: () {},
          ),
        ),
      );

      expect(tester.takeException(), isNull);
    });
  });

  group('MatchHistoryList', () {
    testWidgets('shows one tile per match, in the given order', (tester) async {
      await tester.pumpWidget(
        _wrap(
          MatchHistoryList(
            matches: [
              _match(id: 'a', category: 'Art'),
              _match(id: 'b', category: 'Sports', daysAgo: 1),
            ],
            now: _now,
          ),
        ),
      );

      expect(find.byType(MatchHistoryTile), findsNWidgets(2));
      expect(
        tester.getTopLeft(find.text('Art')).dy,
        lessThan(tester.getTopLeft(find.text('Sports')).dy),
      );
    });

    testWidgets('tapping a tile reports that match', (tester) async {
      MatchResult? opened;
      await tester.pumpWidget(
        _wrap(
          MatchHistoryList(
            matches: [
              _match(id: 'a', category: 'Art'),
              _match(id: 'b', category: 'Sports'),
            ],
            now: _now,
            onMatchTap: (m) => opened = m,
          ),
        ),
      );

      await tester.tap(find.text('Sports'));

      expect(opened?.id, 'b');
    });

    testWidgets('an empty history shows a hint', (tester) async {
      await tester.pumpWidget(_wrap(const MatchHistoryList(matches: [])));

      expect(find.textContaining('No matches yet'), findsOneWidget);
      expect(find.byType(MatchHistoryTile), findsNothing);
    });

    testWidgets('renders in dark mode without errors', (tester) async {
      await tester.pumpWidget(
        _wrap(
          MatchHistoryList(matches: [_match()], now: _now),
          theme: AppTheme.dark,
        ),
      );

      expect(tester.takeException(), isNull);
    });
  });
}
