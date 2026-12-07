import 'package:flutter/foundation.dart' show ChangeNotifier;

import '../../../core/constants/app_brand.dart';
import '../../../core/game/game_config.dart';
import '../../../core/game/game_engine.dart';
import '../../../data/models/answer_record.dart';
import '../../../data/models/game_mode.dart';

/// How one question ended for a player, for the review list.
enum ReviewStatus {
  correct,
  wrong,
  skipped,
  timedOut;

  /// Derives the status of [record].
  static ReviewStatus of(AnswerRecord record) {
    if (record.isCorrect) return ReviewStatus.correct;
    if (record.skipped) return ReviewStatus.skipped;
    if (record.timedOut) return ReviewStatus.timedOut;
    return ReviewStatus.wrong;
  }
}

/// One player's final numbers, derived from a [PlayerResult].
class PlayerSummary {
  PlayerSummary._({
    required this.index,
    required this.result,
    required this.rank,
    required this.isWinner,
  });

  /// Position in turn order (0 = player 1).
  final int index;

  /// The engine's raw result.
  final PlayerResult result;

  /// Competition rank: tied scores share a rank and the next rank is
  /// skipped (scores 50, 50, 30 rank 1, 1, 3).
  final int rank;

  /// True for every player with the top score (several on a tie).
  final bool isWinner;

  String get name => result.name;
  int get score => result.score;
  int get correctCount => result.correctCount;
  int get bestStreak => result.bestStreak;
  List<AnswerRecord> get answers => result.answers;

  /// Questions this player resolved (answered, skipped or timed out).
  int get totalQuestions => result.answers.length;

  /// Share of correct answers from 0.0 to 1.0; 0 without questions.
  double get accuracy =>
      totalQuestions == 0 ? 0 : correctCount / totalQuestions;

  /// [accuracy] as a whole percentage, e.g. 67.
  int get accuracyPercent => (accuracy * 100).round();

  /// Sum of the time taken on every question.
  Duration get totalTime =>
      answers.fold(Duration.zero, (sum, a) => sum + a.timeTaken);
}

/// State of the Results screen: per-player summaries, pass-and-play
/// standings and headline, and whose answers the review list shows.
///
/// Everything is derived once from the finished game's results, so the
/// screen keeps working after the app-wide game is cleared. The only
/// mutable state is the selected player.
class ResultsViewModel extends ChangeNotifier {
  /// [results] in turn order, as returned by the game engine.
  ResultsViewModel({required List<PlayerResult> results, required this.config})
    : players = _summarise(results);

  /// Settings of the finished game (reused by "Play again").
  final GameConfig config;

  /// One summary per player, in turn order.
  final List<PlayerSummary> players;

  int _selectedIndex = 0;

  static List<PlayerSummary> _summarise(List<PlayerResult> results) {
    final top = results.isEmpty
        ? 0
        : results.map((r) => r.score).reduce((a, b) => a > b ? a : b);
    return List.unmodifiable([
      for (var i = 0; i < results.length; i++)
        PlayerSummary._(
          index: i,
          result: results[i],
          rank: 1 + results.where((r) => r.score > results[i].score).length,
          isWinner: results[i].score == top,
        ),
    ]);
  }

  bool get isPassAndPlay => config.mode == GameMode.passAndPlay;

  /// Standings and player chips are shown for pass-and-play with 2+ players.
  bool get hasStandings => isPassAndPlay && players.length > 1;

  /// Players sorted by score (highest first); ties keep turn order.
  List<PlayerSummary> get standings {
    final sorted = [...players];
    // List.sort is not guaranteed stable, so break ties by turn order.
    sorted.sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      return byScore != 0 ? byScore : a.index.compareTo(b.index);
    });
    return List.unmodifiable(sorted);
  }

  /// Every player with the top score, in turn order.
  List<PlayerSummary> get winners =>
      List.unmodifiable(players.where((p) => p.isWinner));

  /// "Alex wins!" or "It's a tie between Alex, Sam and Kim!"; null when
  /// there are no standings to announce.
  String? get headline =>
      hasStandings ? headlineFor([for (final w in winners) w.name]) : null;

  /// Headline for the given winner names (see [headline]).
  static String? headlineFor(List<String> names) {
    if (names.isEmpty) return null;
    if (names.length == 1) return '${names.single} wins!';
    return "It's a tie between ${joinNames(names)}!";
  }

  /// "A", "A and B", "A, B and C".
  static String joinNames(List<String> names) {
    if (names.length <= 1) return names.join();
    final head = names.sublist(0, names.length - 1).join(', ');
    return '$head and ${names.last}';
  }

  /// Index (turn order) of the player whose summary and answers are shown.
  int get selectedIndex => _selectedIndex;

  /// The selected player's summary; null only without players.
  PlayerSummary? get selected =>
      players.isEmpty ? null : players[_selectedIndex];

  /// Shows [index]'s summary and answers; out-of-range values are ignored.
  void selectPlayer(int index) {
    if (index < 0 || index >= players.length || index == _selectedIndex) {
      return;
    }
    _selectedIndex = index;
    notifyListeners();
  }

  /// The result as plain text, for the "Copy result" button:
  ///
  ///     Quiz Arena: Science (Easy)
  ///     I scored 820 points: 7/10 correct (70%), best streak 4.
  ///
  /// In pass-and-play the headline and every player's score are listed.
  String get shareText {
    final title =
        '${AppBrand.name}: ${config.categoryName} (${config.difficulty.label})';
    final player = selected;
    if (player == null) return title;

    if (!hasStandings) {
      return '$title\n'
          'I scored ${player.score} points: '
          '${player.correctCount}/${player.totalQuestions} correct '
          '(${player.accuracyPercent}%), best streak ${player.bestStreak}.';
    }

    final lines = [
      title,
      ?headline, // only added when there is one
      for (final p in standings)
        '${p.rank}. ${p.name}: ${p.score} points '
            '(${p.correctCount}/${p.totalQuestions} correct)',
    ];
    return lines.join('\n');
  }

  /// Short time for the UI: "4.2s" under a minute, otherwise "1:05".
  static String formatDuration(Duration duration) {
    final tenths = (duration.inMilliseconds / 100).round();
    if (tenths < 600) {
      return '${tenths ~/ 10}.${tenths % 10}s';
    }
    final seconds = (duration.inMilliseconds / 1000).round();
    final minutes = seconds ~/ 60;
    final rest = (seconds % 60).toString().padLeft(2, '0');
    return '$minutes:$rest';
  }
}
