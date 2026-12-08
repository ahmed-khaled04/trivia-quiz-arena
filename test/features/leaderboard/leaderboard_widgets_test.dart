import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/theme/app_theme.dart';
import 'package:quiz_arena/data/models/leaderboard_entry.dart';
import 'package:quiz_arena/features/leaderboard/widgets/leaderboard_tile.dart';
import 'package:quiz_arena/features/leaderboard/widgets/player_avatar.dart';
import 'package:quiz_arena/features/leaderboard/widgets/podium.dart';

LeaderboardEntry _entry(int rank, String name, {bool me = false}) =>
    LeaderboardEntry(
      rank: rank,
      playerId: 'p$rank',
      nickname: name,
      score: 1000 - rank * 100,
      isCurrentPlayer: me,
    );

Widget _wrap(Widget child, {ThemeData? theme}) => MaterialApp(
  theme: theme ?? AppTheme.light,
  home: Scaffold(body: child),
);

/// Background colour of the tile's Material.
Color? _tileColor(WidgetTester tester) => tester
    .widget<Material>(
      find.descendant(
        of: find.byType(LeaderboardTile),
        matching: find.byType(Material),
      ),
    )
    .color;

void main() {
  group('Podium', () {
    final top3 = [_entry(1, 'Ann'), _entry(2, 'Bob'), _entry(3, 'Cid')];

    testWidgets('places 2nd, 1st, 3rd from left to right', (tester) async {
      await tester.pumpWidget(_wrap(Podium(entries: top3)));

      final ann = tester.getCenter(find.text('Ann')).dx;
      final bob = tester.getCenter(find.text('Bob')).dx;
      final cid = tester.getCenter(find.text('Cid')).dx;
      expect(bob, lessThan(ann));
      expect(ann, lessThan(cid));
    });

    testWidgets('1st place stands on the tallest pedestal', (tester) async {
      await tester.pumpWidget(_wrap(Podium(entries: top3)));

      double height(int place) =>
          tester.getSize(find.byKey(ValueKey('podium-pedestal-$place'))).height;
      expect(height(0), greaterThan(height(1)));
      expect(height(1), greaterThan(height(2)));
    });

    testWidgets('shows only the top 3', (tester) async {
      await tester.pumpWidget(
        _wrap(Podium(entries: [...top3, _entry(4, 'Dee')])),
      );

      expect(find.text('Dee'), findsNothing);
    });

    testWidgets('works with fewer than 3 players', (tester) async {
      await tester.pumpWidget(_wrap(Podium(entries: [_entry(1, 'Ann')])));

      expect(find.text('Ann'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('marks the current player with "You"', (tester) async {
      await tester.pumpWidget(
        _wrap(Podium(entries: [_entry(1, 'Ann'), _entry(2, 'Bob', me: true)])),
      );

      expect(find.text('You'), findsOneWidget);
    });
  });

  group('LeaderboardTile', () {
    testWidgets('shows rank, nickname and score', (tester) async {
      await tester.pumpWidget(_wrap(LeaderboardTile(entry: _entry(7, 'Eve'))));

      expect(find.text('#7'), findsOneWidget);
      expect(find.text('Eve'), findsOneWidget);
      expect(find.text('300'), findsOneWidget);
      expect(find.text('You'), findsNothing);
    });

    for (final (name, theme) in [
      ('light', AppTheme.light),
      ('dark', AppTheme.dark),
    ]) {
      testWidgets('highlights the current player ($name theme)', (
        tester,
      ) async {
        await tester.pumpWidget(
          _wrap(
            LeaderboardTile(entry: _entry(4, 'Me', me: true)),
            theme: theme,
          ),
        );

        expect(_tileColor(tester), theme.colorScheme.primaryContainer);
        expect(find.text('You'), findsOneWidget);
      });
    }

    testWidgets('other players use the normal surface', (tester) async {
      await tester.pumpWidget(_wrap(LeaderboardTile(entry: _entry(5, 'Max'))));

      expect(_tileColor(tester), AppTheme.light.colorScheme.surface);
    });
  });

  group('PlayerAvatar.initialOf', () {
    test('upper-cases the first letter', () {
      expect(PlayerAvatar.initialOf('quizNinja'), 'Q');
    });

    test('ignores leading spaces', () {
      expect(PlayerAvatar.initialOf('  bob'), 'B');
    });

    test('falls back to "?" for an empty nickname', () {
      expect(PlayerAvatar.initialOf('   '), '?');
    });
  });
}
