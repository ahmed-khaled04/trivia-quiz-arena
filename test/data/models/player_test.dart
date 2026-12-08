import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/data/models/player.dart';

void main() {
  const player = Player(
    id: 'p1',
    nickname: 'tester',
    email: 'tester@example.com',
    avatarId: 'rocket',
    totalScore: 120,
  );

  test('email and avatarId survive a JSON round trip', () {
    final copy = Player.fromJson(player.toJson());

    expect(copy, player);
    expect(copy.email, 'tester@example.com');
    expect(copy.avatarId, 'rocket');
  });

  test('JSON without email or avatarId gives nulls', () {
    final copy = Player.fromJson({'id': 'p2', 'nickname': 'old'});

    expect(copy.email, isNull);
    expect(copy.avatarId, isNull);
  });

  test('copyWith changes the avatar and keeps the rest', () {
    final changed = player.copyWith(avatarId: 'star');

    expect(changed.avatarId, 'star');
    expect(changed.email, player.email);
    expect(changed.nickname, player.nickname);
    expect(changed, isNot(player));
  });
}
