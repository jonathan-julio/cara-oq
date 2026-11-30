abstract interface class PhraseTtsService {
  static const double normalSpeed = 1;
  static const double slowSpeed = 0.5;

  Future<void> speakPhrase(
    String text, {
    required String language,
    required double speed,
  });

  Future<void> stop();

  Future<void> dispose();
}
