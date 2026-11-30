enum VoicePracticeFailure {
  permissionDenied,
  silentAudio,
  interrupted,
  invalidRecording,
  recordingFailed,
  recognitionFailed,
}

class VoicePracticeException implements Exception {
  const VoicePracticeException(this.failure, {this.cause});

  final VoicePracticeFailure failure;
  final Object? cause;
}

abstract interface class VoicePracticeService {
  Future<void> startRecording({
    required Duration referenceDuration,
    required void Function() onInterrupted,
    required void Function() onAutoStop,
  });

  Future<String> stopAndTranscribe();

  Future<void> cancelRecording();

  Future<void> dispose();
}

abstract interface class ContinuousVoicePracticeService
    implements VoicePracticeService {
  Future<void> startContinuousRecording({
    required Duration referenceDuration,
    required String initialPrompt,
    required void Function(String transcript) onPartialTranscript,
    required void Function() onVoiceStarted,
    required void Function() onInterrupted,
    required void Function() onAutoStop,
  });
}
