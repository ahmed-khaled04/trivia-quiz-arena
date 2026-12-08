import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/theme/app_theme.dart';
import 'package:quiz_arena/core/widgets/info_pill.dart';
import 'package:quiz_arena/data/models/challenge.dart';
import 'package:quiz_arena/data/models/difficulty.dart';
import 'package:quiz_arena/features/leaderboard/widgets/challenge_tile.dart';
import 'package:quiz_arena/features/leaderboard/widgets/challenges_section.dart';

final _now = DateTime(2026, 12, 10, 12);

Challenge _challenge({
  ChallengeStatus status = ChallengeStatus.pending,
  bool received = false,
  int senderScore = 800,
  int? receiverScore,
  DateTime? createdAt,
}) => Challenge(
  id: 'c1',
  fromNickname: received ? 'PixelPirate' : 'QuizNinja',
  toNickname: received ? 'QuizNinja' : 'PixelPirate',
  category: 'History',
  difficulty: Difficulty.hard,
  questionCount: 10,
  createdAt: createdAt ?? _now,
  status: status,
  senderScore: senderScore,
  receiverScore: receiverScore,
  direction: received ? ChallengeDirection.received : ChallengeDirection.sent,
);

Widget _wrap(Widget child, {ThemeData? theme}) => MaterialApp(
  theme: theme ?? AppTheme.light,
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

Future<void> _pumpTile(WidgetTester tester, Challenge challenge) =>
    tester.pumpWidget(_wrap(ChallengeTile(challenge: challenge, now: _now)));

/// Label of the tile's status chip.
String _status(WidgetTester tester) =>
    tester.widget<InfoPill>(find.byType(InfoPill)).label;

void main() {
  group('ChallengeTile', () {
    testWidgets('a sent challenge shows who it went to and the details', (
      tester,
    ) async {
      await _pumpTile(tester, _challenge());

      expect(find.text('To PixelPirate'), findsOneWidget);
      expect(
        find.text('History · Hard · 10 questions · Today'),
        findsOneWidget,
      );
    });

    testWidgets('a received challenge shows who it came from', (tester) async {
      await _pumpTile(tester, _challenge(received: true));

      expect(find.text('From PixelPirate'), findsOneWidget);
    });

    testWidgets('pending: "Waiting" when sent, "Your turn" when received', (
      tester,
    ) async {
      await _pumpTile(tester, _challenge());
      expect(_status(tester), 'Waiting');
      // Only the player has a score so far.
      expect(find.text('800 : –'), findsOneWidget);

      await _pumpTile(tester, _challenge(received: true));
      expect(_status(tester), 'Your turn');
      // The opponent played; the player has not.
      expect(find.text('– : 800'), findsOneWidget);
    });

    testWidgets('completed shows Won, Lost or Tied for the player', (
      tester,
    ) async {
      final done = ChallengeStatus.completed;

      await _pumpTile(tester, _challenge(status: done, receiverScore: 500));
      expect(_status(tester), 'Won');
      expect(find.text('800 : 500'), findsOneWidget);

      // Received: the player is the receiver, so their score comes first.
      await _pumpTile(
        tester,
        _challenge(status: done, received: true, receiverScore: 500),
      );
      expect(_status(tester), 'Lost');
      expect(find.text('500 : 800'), findsOneWidget);

      await _pumpTile(tester, _challenge(status: done, receiverScore: 800));
      expect(_status(tester), 'Tied');
    });

    testWidgets('expired challenges say so', (tester) async {
      await _pumpTile(tester, _challenge(status: ChallengeStatus.expired));

      expect(_status(tester), 'Expired');
    });

    testWidgets('reads as one sentence for screen readers', (tester) async {
      final handle = tester.ensureSemantics();
      await _pumpTile(tester, _challenge(received: true));

      expect(
        find.bySemanticsLabel(
          RegExp(r'^Received from PixelPirate\..*Your turn'),
        ),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('is only tappable when onTap is set', (tester) async {
      await _pumpTile(tester, _challenge());
      expect(find.byIcon(Icons.chevron_right_rounded), findsNothing);
      expect(tester.widget<InkWell>(find.byType(InkWell)).onTap, isNull);

      var taps = 0;
      await tester.pumpWidget(
        _wrap(
          ChallengeTile(
            challenge: _challenge(),
            now: _now,
            onTap: () => taps++,
          ),
        ),
      );
      await tester.tap(find.byType(ChallengeTile));

      expect(taps, 1);
      expect(find.byIcon(Icons.chevron_right_rounded), findsOneWidget);
    });

    testWidgets('screen readers can activate a tappable tile', (tester) async {
      final handle = tester.ensureSemantics();
      var taps = 0;
      await tester.pumpWidget(
        _wrap(
          ChallengeTile(
            challenge: _challenge(),
            now: _now,
            onTap: () => taps++,
          ),
        ),
      );

      expect(
        tester.getSemantics(find.byType(ChallengeTile)),
        isSemantics(isButton: true, hasTapAction: true),
      );
      tester.semantics.tap(find.semantics.byLabel(RegExp(r"^Sent to")));
      expect(taps, 1);
      handle.dispose();
    });

    testWidgets('long names do not overflow a narrow phone', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.reset);

      await _pumpTile(
        tester,
        Challenge(
          id: 'c9',
          fromNickname: 'QuizNinja',
          toNickname: 'AVeryLongNicknameThatKeepsGoingAndGoing',
          category: 'Entertainment: Musicals & Theatres',
          difficulty: Difficulty.medium,
          questionCount: 10,
          createdAt: _now,
          status: ChallengeStatus.completed,
          senderScore: 12345,
          receiverScore: 12000,
        ),
      );

      expect(tester.takeException(), isNull);
    });
  });

  group('ChallengesSection', () {
    testWidgets('lists received before sent, with counts', (tester) async {
      await tester.pumpWidget(
        _wrap(
          ChallengesSection(
            received: [_challenge(received: true)],
            sent: [_challenge(), _challenge()],
            now: _now,
          ),
        ),
      );

      expect(find.text('Received (1)'), findsOneWidget);
      expect(find.text('Sent (2)'), findsOneWidget);
      expect(find.byType(ChallengeTile), findsNWidgets(3));
      expect(
        tester.getTopLeft(find.text('Received (1)')).dy,
        lessThan(tester.getTopLeft(find.text('Sent (2)')).dy),
      );
    });

    testWidgets('tapping a tile reports that challenge', (tester) async {
      Challenge? opened;
      await tester.pumpWidget(
        _wrap(
          ChallengesSection(
            received: [_challenge(received: true)],
            sent: [_challenge()],
            now: _now,
            onChallengeTap: (c) => opened = c,
          ),
        ),
      );

      await tester.tap(find.text('From PixelPirate'));
      expect(opened?.direction, ChallengeDirection.received);

      await tester.tap(find.text('To PixelPirate'));
      expect(opened?.direction, ChallengeDirection.sent);
    });

    testWidgets('empty lists show a hint', (tester) async {
      await tester.pumpWidget(
        _wrap(const ChallengesSection(received: [], sent: [])),
      );

      expect(find.text('No challenges from friends yet.'), findsOneWidget);
      expect(find.text("You haven't challenged anyone yet."), findsOneWidget);
      expect(find.byType(ChallengeTile), findsNothing);
    });

    testWidgets('renders in dark mode without errors', (tester) async {
      await tester.pumpWidget(
        _wrap(
          ChallengesSection(
            received: [_challenge(received: true)],
            sent: [_challenge(status: ChallengeStatus.expired)],
            now: _now,
          ),
          theme: AppTheme.dark,
        ),
      );

      expect(tester.takeException(), isNull);
    });
  });
}
