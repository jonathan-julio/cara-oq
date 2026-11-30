enum RecognitionDifficulty {
  easy('Fácil', 0.70, 0.75, 0.66),
  medium('Médio', 0.85, 0.90, 0.80),
  hard('Difícil', 1, 1, 1);

  const RecognitionDifficulty(
    this.label,
    this.minimumAccuracy,
    this.minimumWordSimilarity,
    this.minimumPhoneticSimilarity,
  );

  final String label;
  final double minimumAccuracy;
  final double minimumWordSimilarity;
  final double minimumPhoneticSimilarity;
}
