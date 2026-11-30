import 'dart:async';

abstract interface class LearningProgressRepository {
  Stream<String> get songProgressChanges;

  Future<Set<String>> getLearnedPhraseIds(String songId);

  Future<Map<String, Set<String>>> getAllLearnedPhraseIds();

  Future<void> markPhraseLearned(String songId, String phraseId);
}
