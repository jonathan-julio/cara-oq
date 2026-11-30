abstract final class VoiceRecordingSettings {
  static const Duration amplitudeInterval = Duration(milliseconds: 100);
  static const Duration silenceDuration = Duration(milliseconds: 1500);
  static const Duration maximumDuration = Duration(seconds: 10);
  static const Duration recordingGracePeriod = Duration(seconds: 3);
  static const double minimumAmplitudeDbfs = -45;

  static Duration maximumDurationFor(Duration referenceDuration) {
    return referenceDuration > Duration.zero
        ? referenceDuration + recordingGracePeriod
        : maximumDuration;
  }
}
