import '../models/question_pack.dart';

/// Manages custom question packs.
abstract interface class PackRepository {
  /// Packs created by the current player.
  Future<List<QuestionPack>> getMyPacks();

  /// Packs shared by other players.
  Future<List<QuestionPack>> getSharedPacks();

  /// Creates the pack, or replaces the one with the same id.
  Future<QuestionPack> savePack(QuestionPack pack);

  Future<void> deletePack(String id);

  /// Marks one of my packs as shared and returns the updated pack.
  Future<QuestionPack> sharePack(String id);
}
