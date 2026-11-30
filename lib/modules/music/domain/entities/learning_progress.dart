class LearningProgress {
  const LearningProgress({
    required this.totalPhraseCount,
    required this.learnedPhraseCount,
  });

  final int totalPhraseCount;
  final int learnedPhraseCount;

  double get stageCompletion {
    if (totalPhraseCount == 0) {
      return 0;
    }
    return (learnedPhraseCount / totalPhraseCount).clamp(0, 1);
  }

  double get percentage => stageCompletion * 50;

  int get displayPercentage => percentage.round();

  bool get isFirstStageComplete =>
      totalPhraseCount > 0 && learnedPhraseCount >= totalPhraseCount;
}
