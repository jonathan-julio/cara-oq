import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:record/record.dart';
import 'package:whisper_ggml/whisper_ggml.dart';

import '../../domain/services/voice_practice_service.dart';
import 'voice_recording_settings.dart';

class WhisperVoicePracticeService
    implements VoicePracticeService, ContinuousVoicePracticeService {
  WhisperVoicePracticeService({
    AudioRecorder? recorder,
    WhisperController? whisper,
  }) : _recorder = recorder ?? AudioRecorder(),
       _whisper = whisper ?? WhisperController();

  static const WhisperModel _model = WhisperModel.tinyEn;
  final AudioRecorder _recorder;
  final WhisperController _whisper;

  StreamSubscription<RecordState>? _stateSubscription;
  StreamSubscription<Amplitude>? _amplitudeSubscription;
  StreamSubscription<List<int>>? _audioSubscription;
  StreamSubscription<String>? _partialSubscription;
  WhisperLiveSession? _liveSession;
  Timer? _silenceTimer;
  Timer? _maximumDurationTimer;
  void Function(String transcript)? _onPartialTranscript;
  void Function()? _onVoiceStarted;
  void Function()? _onInterrupted;
  void Function()? _onAutoStop;
  bool _isRecording = false;
  bool _isStopping = false;
  bool _isDisposed = false;
  bool _hasDetectedVoice = false;

  @override
  Future<void> startRecording({
    required Duration referenceDuration,
    required void Function() onInterrupted,
    required void Function() onAutoStop,
  }) => startContinuousRecording(
    referenceDuration: referenceDuration,
    initialPrompt: '',
    onPartialTranscript: (_) {},
    onVoiceStarted: () {},
    onInterrupted: onInterrupted,
    onAutoStop: onAutoStop,
  );

  @override
  Future<void> startContinuousRecording({
    required Duration referenceDuration,
    required String initialPrompt,
    required void Function(String transcript) onPartialTranscript,
    required void Function() onVoiceStarted,
    required void Function() onInterrupted,
    required void Function() onAutoStop,
  }) async {
    if (_isDisposed) {
      throw StateError('The voice practice service is disposed.');
    }
    if (!await _recorder.hasPermission()) {
      throw const VoicePracticeException(VoicePracticeFailure.permissionDenied);
    }

    _onInterrupted = onInterrupted;
    _onAutoStop = onAutoStop;
    _onPartialTranscript = onPartialTranscript;
    _onVoiceStarted = onVoiceStarted;
    _hasDetectedVoice = false;
    _stateSubscription ??= _recorder.onStateChanged().listen(
      _handleRecorderState,
      onError: (Object error) => _handleInterruption(),
    );

    try {
      final String modelPath = await _whisper.getPath(_model);
      if (!await File(modelPath).exists()) {
        await _whisper.downloadModel(_model);
      }
      _liveSession = await startWhisperLiveSession(
        modelPath: modelPath,
        lang: 'en',
        initialPrompt: initialPrompt,
        keepModelLoaded: true,
      );
      _partialSubscription = _liveSession!.partials.listen((String transcript) {
        if (_isRecording && !_isStopping) {
          _onPartialTranscript?.call(transcript);
        }
      }, onError: (Object error) => _handleInterruption());
      final Stream<List<int>> audioStream = await _recorder.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: 16000,
          numChannels: 1,
        ),
      );
      _audioSubscription = audioStream.listen(
        (List<int> bytes) => _liveSession?.feed(
          bytes is Uint8List ? bytes : Uint8List.fromList(bytes),
        ),
        onError: (Object error) => _handleInterruption(),
      );
      _isRecording = true;
      _amplitudeSubscription = _recorder
          .onAmplitudeChanged(VoiceRecordingSettings.amplitudeInterval)
          .listen(
            _handleAmplitude,
            onError: (Object error) => _handleInterruption(),
          );
      _maximumDurationTimer = Timer(
        VoiceRecordingSettings.maximumDurationFor(referenceDuration),
        _triggerAutoStop,
      );
    } on Exception catch (error) {
      final VoicePracticeFailure failure = _liveSession == null
          ? VoicePracticeFailure.recognitionFailed
          : VoicePracticeFailure.recordingFailed;
      await _cleanupRecording();
      throw VoicePracticeException(failure, cause: error);
    }
  }

  @override
  Future<String> stopAndTranscribe() async {
    if (!_isRecording) {
      throw const VoicePracticeException(VoicePracticeFailure.invalidRecording);
    }

    _isStopping = true;
    _cancelAutomaticStopMonitoring();
    _onAutoStop = null;
    try {
      await _recorder.stop();
      _isRecording = false;
      await _audioSubscription?.cancel();
      _audioSubscription = null;
      final WhisperLiveSession? liveSession = _liveSession;
      _liveSession = null;
      final String transcript = await liveSession?.stop() ?? '';
      await _partialSubscription?.cancel();
      _partialSubscription = null;
      if (!_hasDetectedVoice) {
        throw const VoicePracticeException(VoicePracticeFailure.silentAudio);
      }
      return transcript.trim();
    } on Exception catch (error) {
      _isRecording = false;
      await _cleanupRecording();
      if (error is VoicePracticeException) {
        rethrow;
      }
      throw VoicePracticeException(
        VoicePracticeFailure.recognitionFailed,
        cause: error,
      );
    } finally {
      _isStopping = false;
      _onInterrupted = null;
      _onPartialTranscript = null;
      _onVoiceStarted = null;
    }
  }

  @override
  Future<void> cancelRecording() async {
    if (_isRecording) {
      _isStopping = true;
      try {
        await _recorder.cancel();
      } finally {
        _isRecording = false;
        _isStopping = false;
        await _cleanupRecording();
      }
      return;
    }
    await _cleanupRecording();
  }

  @override
  Future<void> dispose() async {
    if (_isDisposed) {
      return;
    }
    _isDisposed = true;
    try {
      await cancelRecording();
    } finally {
      await _stateSubscription?.cancel();
      await _recorder.dispose();
    }
  }

  void _handleRecorderState(RecordState state) {
    if (state == RecordState.stop && _isRecording && !_isStopping) {
      _handleInterruption();
    }
  }

  void _handleInterruption() {
    if (!_isRecording || _isStopping) {
      return;
    }
    _isRecording = false;
    _onInterrupted?.call();
    unawaited(_cleanupRecording());
  }

  void _handleAmplitude(Amplitude amplitude) {
    if (!_isRecording || _isStopping) {
      return;
    }
    if (amplitude.current >= VoiceRecordingSettings.minimumAmplitudeDbfs) {
      if (!_hasDetectedVoice) {
        _onVoiceStarted?.call();
      }
      _hasDetectedVoice = true;
      _silenceTimer?.cancel();
      _silenceTimer = null;
      return;
    }
    if (!_hasDetectedVoice) {
      return;
    }
    _silenceTimer ??= Timer(
      VoiceRecordingSettings.silenceDuration,
      _triggerAutoStop,
    );
  }

  void _triggerAutoStop() {
    if (!_isRecording || _isStopping) {
      return;
    }
    final void Function()? onAutoStop = _onAutoStop;
    _onAutoStop = null;
    _cancelAutomaticStopMonitoring();
    onAutoStop?.call();
  }

  void _cancelAutomaticStopMonitoring() {
    _silenceTimer?.cancel();
    _silenceTimer = null;
    _maximumDurationTimer?.cancel();
    _maximumDurationTimer = null;
    unawaited(_amplitudeSubscription?.cancel());
    _amplitudeSubscription = null;
  }

  Future<void> _cleanupRecording() async {
    _cancelAutomaticStopMonitoring();
    _onInterrupted = null;
    _onAutoStop = null;
    _onPartialTranscript = null;
    _onVoiceStarted = null;
    await _audioSubscription?.cancel();
    _audioSubscription = null;
    await _partialSubscription?.cancel();
    _partialSubscription = null;
    final WhisperLiveSession? liveSession = _liveSession;
    _liveSession = null;
    await liveSession?.stop();
  }
}
