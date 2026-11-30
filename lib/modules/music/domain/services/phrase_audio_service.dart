abstract interface class PhraseAudioService {
  Future<void> playAsset(String assetPath, {required double speed});

  Future<void> setSpeed(double speed);

  Future<void> stop();

  Future<void> dispose();
}
