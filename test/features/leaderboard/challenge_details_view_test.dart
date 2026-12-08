import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:quiz_arena/core/theme/app_theme.dart';
import 'package:quiz_arena/core/widgets/tinted_icon_badge.dart';
import 'package:quiz_arena/data/mock/mock_challenge_repository.dart';
import 'package:quiz_arena/data/mock/mock_player_stats_repository.dart';
import 'package:quiz_arena/data/mock/mock_quiz_repository.dart';
import 'package:quiz_arena/data/models/challenge.dart';
import 'package:quiz_arena/data/models/difficulty.dart';
import 'package:quiz_arena/data/models/question.dart';
import 'package:quiz_arena/data/repositories/challenge_repository.dart';
import 'package:quiz_arena/data/repositories/settings_repository.dart';
import 'package:quiz_arena/features/game/view_models/game_view_model.dart';
import 'package:quiz_arena/features/leaderboard/view_models/challenge_details_view_model.dart';
import 'package:quiz_arena/features/leaderboard/views/challenge_details_view.dart';

import '../../helpers/test_app.dart';

final _now = DateTime(2026, 12, 10, 12);

/// A challenge between QuizNinja (the player) and PixelPirate.
Challenge _challenge({
  ChallengeStatus status = ChallengeStatus.completed,
  bool received = false,
  int senderScore = 910,
  int? receiverScore = 740,
  int daysAgo = 2,
}) => Challenge(
  id: 'c1',
  fromNickname: received ? 'PixelPirate' : 'QuizNinja',
  toNickname: received ? 'QuizNinja' : 'PixelPirate',
  category: 'History',
  difficulty: Difficulty.hard,
  questionCount: 10,
  createdAt: _now.subtract(Duration(days: daysAgo)),
  status: status,
  senderScore: senderScore,
  receiverScore: receiverScore,
  direction: received ? ChallengeDirection.received : ChallengeDirection.sent,
);

/// Hands out questions only once [gate] completes: [result], or none.
class _GatedChallengeRepository extends MockChallengeRepository {
  final gate = Completer<void>();
  List<Question> result = const [];

  @override
  Future<List<Question>> getChallengeQuestions(String challengeId) async {
    await gate.future;
    return result;
  }
}

/// The page on its own, with the providers its Play button needs.
Future<void> _pump(
  WidgetTester tester,
  Challenge? challenge, {
  ThemeData? theme,
  ChallengeRepository? challenges,
}) async {
  final settings = await testSettingsRepository();
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<SettingsRepository>.value(value: settings),
        Provider<ChallengeRepository>.value(
          value: challenges ?? MockChallengeRepository(),
        ),
        ChangeNotifierProvider(
          create: (_) => GameViewModel(
            quizRepository: MockQuizRepository(),
            statsRepository: MockPlayerStatsRepository(),
          ),
        ),
      ],
      child: MaterialApp(
        theme: theme ?? AppTheme.light,
        home: ChallengeDetailsView(challenge: challenge, now: _now),
      ),
    ),
  );
}

final _playButton = find.widgetWithText(FilledButton, 'Play challenge');

void main() {
  group('banner', () {
    testWidgets('a win says by how much', (tester) async {
      await _pump(tester, _challenge());

      expect(find.text('You won!'), findsOneWidget);
      expect(find.text('You beat PixelPirate by 170 points.'), findsOneWidget);
      expect(
        tester.widget<TintedIconBadge>(find.byType(TintedIconBadge)).icon,
        Icons.emoji_events_rounded,
      );
    });

    testWidgets('a loss names the winner', (tester) async {
      // Received: the player is the receiver and scored 740 against 910.
      await _pump(tester, _challenge(received: true));

      expect(find.text('PixelPirate won'), findsOneWidget);
      expect(find.text('PixelPirate beat you by 170 points.'), findsOneWidget);
    });

    testWidgets('a tie and a one-point margin', (tester) async {
      await _pump(tester, _challenge(receiverScore: 910));
      expect(find.text("It's a tie"), findsOneWidget);
      expect(find.text('You both scored 910 points.'), findsOneWidget);

      await _pump(tester, _challenge(receiverScore: 909));
      expect(find.text('You beat PixelPirate by 1 point.'), findsOneWidget);
    });

    testWidgets('pending: waiting when sent, your turn when received', (
      tester,
    ) async {
      final pending = ChallengeStatus.pending;

      await _pump(tester, _challenge(status: pending, receiverScore: null));
      expect(find.text('Waiting for PixelPirate'), findsOneWidget);
      expect(find.textContaining('910 points is the score'), findsOneWidget);

      await _pump(
        tester,
        _challenge(status: pending, received: true, receiverScore: null),
      );
      expect(find.text('Your turn'), findsOneWidget);
      expect(
        find.text("Beat PixelPirate's 910 points to win."),
        findsOneWidget,
      );
    });

    testWidgets('expired says who did not play', (tester) async {
      final expired = ChallengeStatus.expired;

      await _pump(tester, _challenge(status: expired, receiverScore: null));
      expect(find.text('Challenge expired'), findsOneWidget);
      expect(find.text("PixelPirate didn't play in time."), findsOneWidget);

      await _pump(
        tester,
        _challenge(status: expired, received: true, receiverScore: null),
      );
      expect(find.text("You didn't play in time."), findsOneWidget);
    });
  });

  group('scores', () {
    testWidgets('the player is on the left, the opponent on the right', (
      tester,
    ) async {
      await _pump(tester, _challenge());

      final meX = tester.getCenter(find.text('QuizNinja')).dx;
      final themX = tester.getCenter(find.text('PixelPirate')).dx;
      expect(meX, lessThan(themX));
      expect(tester.getCenter(find.text('910')).dx, closeTo(meX, 1));
      expect(tester.getCenter(find.text('740')).dx, closeTo(themX, 1));
      expect(find.text('You'), findsOneWidget);
      expect(find.text('Opponent'), findsOneWidget);
    });

    testWidgets('only the winner gets a trophy', (tester) async {
      await _pump(tester, _challenge());
      // One in the banner, one over the winner's avatar.
      final trophies = find.byIcon(Icons.emoji_events_rounded);
      expect(trophies, findsNWidgets(2));
      expect(
        tester.getCenter(trophies.last).dx,
        closeTo(tester.getCenter(find.text('QuizNinja')).dx, 1),
      );

      // A tie: no winner, no trophy (the banner shows a handshake).
      await _pump(tester, _challenge(receiverScore: 910));
      expect(find.byIcon(Icons.emoji_events_rounded), findsNothing);
    });

    testWidgets('a player who has not played shows a dash', (tester) async {
      await _pump(
        tester,
        _challenge(status: ChallengeStatus.pending, receiverScore: null),
      );

      expect(find.text('–'), findsOneWidget);
      expect(find.text('Not played yet'), findsOneWidget);
    });

    testWidgets('both scores read as one sentence', (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(
        tester,
        _challenge(status: ChallengeStatus.pending, receiverScore: null),
      );

      expect(
        find.bySemanticsLabel(
          "Your score 910. PixelPirate's score not played yet.",
        ),
        findsOneWidget,
      );
      handle.dispose();
    });
  });

  group('play', () {
    testWidgets('only a received, pending challenge has a Play button', (
      tester,
    ) async {
      final pending = ChallengeStatus.pending;

      await _pump(
        tester,
        _challenge(status: pending, received: true, receiverScore: null),
      );
      expect(_playButton, findsOneWidget);

      await _pump(tester, _challenge(status: pending, receiverScore: null));
      expect(_playButton, findsNothing);

      await _pump(tester, _challenge(received: true));
      expect(_playButton, findsNothing);

      await _pump(
        tester,
        _challenge(
          status: ChallengeStatus.expired,
          received: true,
          receiverScore: null,
        ),
      );
      expect(_playButton, findsNothing);
    });

    testWidgets('shows a spinner while the questions load, then any error', (
      tester,
    ) async {
      final repo = _GatedChallengeRepository();
      await _pump(
        tester,
        _challenge(
          status: ChallengeStatus.pending,
          received: true,
          receiverScore: null,
        ),
        challenges: repo,
      );

      await tester.tap(_playButton);
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(tester.widget<FilledButton>(_playButton).onPressed, isNull);

      // No questions came back: the player is told and can try again.
      repo.gate.complete();
      await tester.pumpAndSettle();
      expect(find.text(ChallengeDetailsViewModel.loadError), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(tester.widget<FilledButton>(_playButton).onPressed, isNotNull);
    });

    testWidgets('the button is as wide as the page on a tablet', (
      tester,
    ) async {
      setWindowSize(tester, const Size(1280, 800));
      await _pump(
        tester,
        _challenge(
          status: ChallengeStatus.pending,
          received: true,
          receiverScore: null,
        ),
      );

      // 600 wide page minus its padding on both sides.
      expect(tester.getSize(_playButton).width, lessThanOrEqualTo(600));
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('shows category, difficulty, question count and date', (
    tester,
  ) async {
    await _pump(tester, _challenge());

    expect(find.text('History'), findsOneWidget);
    expect(find.text('Hard'), findsOneWidget);
    expect(find.text('10 questions'), findsOneWidget);
    expect(find.text('Sent 2 days ago'), findsOneWidget);

    await _pump(tester, _challenge(received: true, daysAgo: 0));
    expect(find.text('Received today'), findsOneWidget);
  });

  testWidgets('without a challenge, says so and goes back', (tester) async {
    final router = GoRouter(
      initialLocation: '/details',
      routes: [
        GoRoute(
          path: '/profile',
          builder: (context, state) => const Text('Profile page'),
        ),
        GoRoute(
          path: '/details',
          builder: (context, state) =>
              const ChallengeDetailsView(challenge: null),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    );

    expect(find.text('Challenge not available'), findsOneWidget);

    // Nothing to pop (e.g. after a web refresh): goes to Profile instead.
    await tester.tap(find.text('Go back'));
    await tester.pumpAndSettle();
    expect(find.text('Profile page'), findsOneWidget);
  });

  testWidgets('long names do not overflow a narrow phone', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.reset);

    await _pump(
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

  testWidgets('stays a readable width on a tablet', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1280, 800);
    addTearDown(tester.view.reset);

    await _pump(tester, _challenge());

    expect(tester.getSize(find.byType(ListView)).width, 600);
    expect(tester.takeException(), isNull);
  });

  testWidgets('renders in dark mode without errors', (tester) async {
    await _pump(tester, _challenge(), theme: AppTheme.dark);

    expect(tester.takeException(), isNull);
  });
}
