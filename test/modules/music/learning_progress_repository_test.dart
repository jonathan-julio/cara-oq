import 'package:cara_oq/modules/music/data/repositories/shared_preferences_learning_progress_repository.dart';
import 'package:cara_oq/modules/music/domain/entities/learning_progress.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('calculates proportional progress capped at exactly fifty percent', () {
    const LearningProgress empty = LearningProgress(
      totalPhraseCount: 0,
      learnedPhraseCount: 0,
    );
    const LearningProgress partial = LearningProgress(
      totalPhraseCount: 10,
      learnedPhraseCount: 2,
    );
    const LearningProgress complete = LearningProgress(
      totalPhraseCount: 10,
      learnedPhraseCount: 10,
    );

    expect(empty.percentage, 0);
    expect(empty.isFirstStageComplete, isFalse);
    expect(partial.percentage, 10);
    expect(complete.percentage, 50);
    expect(complete.isFirstStageComplete, isTrue);
  });

  test(
    'persists learned phrases independently per song and idempotently',
    () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferencesLearningProgressRepository repository =
          SharedPreferencesLearningProgressRepository();

      await repository.markPhraseLearned('song-a', 'phrase-1');
      await repository.markPhraseLearned('song-a', 'phrase-2');
      await repository.markPhraseLearned('song-a', 'phrase-2');
      await repository.markPhraseLearned('song-b', 'phrase-1');

      final SharedPreferencesLearningProgressRepository reopenedRepository =
          SharedPreferencesLearningProgressRepository();
      expect(await reopenedRepository.getLearnedPhraseIds('song-a'), <String>{
        'phrase-1',
        'phrase-2',
      });
      expect(await reopenedRepository.getLearnedPhraseIds('song-b'), <String>{
        'phrase-1',
      });
    },
  );
}
