import 'package:flutter/foundation.dart' show ChangeNotifier;

import '../../../core/game/game_config.dart';
import '../../../core/utils/validators.dart';
import '../../../data/models/challenge.dart';
import '../../../data/models/difficulty.dart';
import '../../../data/models/game_mode.dart';
import '../../../data/models/question.dart';
import '../../../data/repositories/challenge_repository.dart';

/// "Send challenge" on Results: sends the questions the player just
/// answered, with their score, to the friend picked on Game Setup.
///
/// The questions and score are copied when it is created, so sending still
/// works after the finished game is cleared. The nickname can be corrected
/// here, so a typo does not mean playing the round again.
class SendChallengeViewModel extends ChangeNotifier {
  SendChallengeViewModel({
    required this._challengeRepository,
    required String friendNickname,
    required this.category,
    required this.difficulty,
    required List<Question> questions,
    required this.score,
  }) : _friendNickname = friendNickname.trim(),
       questions = List.unmodifiable(questions);

  /// For a finished game: null unless it is a new challenge (started from
  /// Game Setup, not answering a received one) with a friend to send to and
  /// enough questions for the friend to play.
  static SendChallengeViewModel? forGame({
    required ChallengeRepository challengeRepository,
    required GameConfig config,
    required List<Question> questions,
    required int score,
  }) {
    final friend = config.friendNickname?.trim() ?? '';
    if (config.mode != GameMode.challenge ||
        config.challengeId != null ||
        friend.isEmpty ||
        questions.length < GameConfig.minQuestions) {
      return null;
    }
    return SendChallengeViewModel(
      challengeRepository: challengeRepository,
      friendNickname: friend,
      category: config.categoryName,
      difficulty: config.difficulty,
      questions: questions,
      score: score,
    );
  }

  static const genericError =
      "Couldn't send the challenge. Check your connection and try again.";

  final ChallengeRepository _challengeRepository;

  /// Category name saved with the challenge.
  final String category;
  final Difficulty difficulty;

  /// The questions the player answered, in order.
  final List<Question> questions;

  /// The player's score, for the friend to beat.
  final int score;

  String _friendNickname;
  bool _isSending = false;
  Challenge? _sent;
  String? _errorMessage;
  bool _disposed = false;

  String get friendNickname => _friendNickname;

  /// True while the challenge is being sent.
  bool get isSending => _isSending;

  /// The saved challenge once sent; null before.
  Challenge? get sent => _sent;
  bool get isSent => _sent != null;

  /// User-friendly message for the last failed send; null when fine.
  String? get errorMessage => _errorMessage;

  /// Inline error for the nickname field; null while it is empty so the
  /// field is not red before the player types.
  String? get nicknameError =>
      _friendNickname.isEmpty ? null : Validators.nickname(_friendNickname);

  bool get canSend =>
      !_isSending &&
      !isSent &&
      _friendNickname.isNotEmpty &&
      Validators.nickname(_friendNickname) == null;

  /// Corrects the friend's nickname; ignored once sent or while sending.
  void setFriendNickname(String value) {
    final nickname = value.trim();
    if (_isSending || isSent || nickname == _friendNickname) return;
    _friendNickname = nickname;
    _errorMessage = null;
    _notify();
  }

  /// Sends the challenge. Returns true once sent; false, with
  /// [errorMessage] set, when it fails. Ignored (false) while a send is
  /// running or after it has succeeded (double taps).
  Future<bool> send() async {
    if (!canSend) return false;
    _isSending = true;
    _errorMessage = null;
    _notify();
    try {
      _sent = await _challengeRepository.sendChallenge(
        toNickname: _friendNickname,
        category: category,
        difficulty: difficulty,
        questions: questions,
        senderScore: score,
      );
      return true;
    } on Exception catch (e) {
      _errorMessage = _friendlyMessage(e);
      return false;
    } catch (_) {
      _errorMessage = genericError;
      return false;
    } finally {
      _isSending = false;
      _notify();
    }
  }

  /// The repository's own messages (`Exception: No player is called "x".`)
  /// without the prefix; anything else (offline, timeout) gets
  /// [genericError].
  static String _friendlyMessage(Exception e) {
    const prefix = 'Exception: ';
    final text = e.toString();
    if (!text.startsWith(prefix)) return genericError;
    final message = text.substring(prefix.length).trim();
    return message.isEmpty ? genericError : message;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
