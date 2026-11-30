import 'dart:async';

import 'package:get/get.dart';

import '../../domain/entities/phrase.dart';
import '../../domain/entities/learning_progress.dart';
import '../../domain/entities/recognition_difficulty.dart';
import '../../domain/entities/song.dart';
import '../../domain/repositories/learning_progress_repository.dart';
import '../../domain/repositories/song_repository.dart';
import '../../domain/services/phrase_audio_service.dart';
import '../../domain/services/phrase_attempt_evaluator.dart';
import '../../domain/services/phrase_tts_service.dart';
import '../../domain/services/voice_practice_service.dart';

class LearningController extends GetxController {
  LearningController({
    required this.song,
    required SongRepository songRepository,
    required LearningProgressRepository learningProgressRepository,
    required PhraseAudioService audioPlayer,
    required PhraseAttemptEvaluator phraseAttemptEvaluator,
    required VoicePracticeService voicePracticeService,
    required PhraseTtsService ttsService,
    RecognitionDifficulty Function()? currentDifficulty,
  }) : _songRepository = songRepository,
       _learningProgressRepository = learningProgressRepository,
       _audioPlayer = audioPlayer,
       _phraseAttemptEvaluator = phraseAttemptEvaluator,
       _voicePracticeService = voicePracticeService,
       _ttsService = ttsService,
       currentDifficulty =
           currentDifficulty ?? (() => RecognitionDifficulty.easy);

  final Song song;
  final SongRepository _songRepository;
  final LearningProgressRepository _learningProgressRepository;
  final PhraseAudioService _audioPlayer;
  final PhraseAttemptEvaluator _phraseAttemptEvaluator;
  final VoicePracticeService _voicePracticeService;
  final PhraseTtsService _ttsService;
  final RecognitionDifficulty Function() currentDifficulty;
  final RxList<Phrase> phrases = <Phrase>[].obs;
  final RxSet<String> learnedPhraseIds = <String>{}.obs;
  final RxInt currentIndex = 0.obs;
  final RxBool isLoading = true.obs;
  final RxBool isPlaying = false.obs;
  final RxBool isSlowPlayback = false.obs;
  final Rx<VoicePracticeStatus> voicePracticeStatus =
      VoicePracticeStatus.idle.obs;
  final Rxn<PhraseWord> selectedWord = Rxn<PhraseWord>();
  final RxnString errorMessage = RxnString();
  final RxnString audioErrorMessage = RxnString();
  final RxnString voiceTranscript = RxnString();
  final RxnString voiceErrorMessage = RxnString();
  final Rxn<PhraseAttemptResult> phraseAttemptResult =
      Rxn<PhraseAttemptResult>();
  final RxnString progressErrorMessage = RxnString();
  final RxBool isTtsPlaying = false.obs;
  final RxBool isSlowPhraseTtsPlayback = false.obs;
  final RxBool isSlowWordTtsPlayback = false.obs;
  final RxBool hasDetectedVoice = false.obs;
  final RxnString ttsErrorMessage = RxnString();

  Phrase? get currentPhrase {
    if (currentIndex.value < 0 || currentIndex.value >= phrases.length) {
      return null;
    }
    return phrases[currentIndex.value];
  }

  bool get canGoBack => currentIndex.value > 0;
  bool get canGoForward {
    if (currentIndex.value < 0 || currentIndex.value >= phrases.length - 1) {
      return false;
    }
    final Phrase? current = currentPhrase;
    final Phrase next = phrases[currentIndex.value + 1];
    return learnedPhraseIds.contains(next.id) ||
        (current != null && learnedPhraseIds.contains(current.id));
  }

  LearningProgress get learningProgress => LearningProgress(
    totalPhraseCount: phrases.length,
    learnedPhraseCount: learnedPhraseIds.length,
  );
  bool get isFirstStageComplete => learningProgress.isFirstStageComplete;
  bool get isVoicePracticeBusy =>
      voicePracticeStatus.value == VoicePracticeStatus.starting ||
      voicePracticeStatus.value == VoicePracticeStatus.recording ||
      voicePracticeStatus.value == VoicePracticeStatus.processing;
  bool get canPlayReference => !isVoicePracticeBusy;
  RecognitionDifficulty get recognitionDifficulty => currentDifficulty();

  @override
  void onInit() {
    super.onInit();
    unawaited(loadPhrases());
  }

  @override
  void onClose() {
    unawaited(_disposeServices());
    super.onClose();
  }

  Future<void> _disposeServices() async {
    await _voicePracticeService.dispose();
    await _audioPlayer.dispose();
    await _ttsService.dispose();
  }

  Future<void> loadPhrases() async {
    isLoading.value = true;
    errorMessage.value = null;
    progressErrorMessage.value = null;
    voiceTranscript.value = null;
    voiceErrorMessage.value = null;
    phraseAttemptResult.value = null;
    hasDetectedVoice.value = false;
    voicePracticeStatus.value = VoicePracticeStatus.idle;
    try {
      final List<Phrase> loadedPhrases = await _songRepository.getPhrases(song);
      final Set<String> validPhraseIds = loadedPhrases
          .map((Phrase phrase) => phrase.id)
          .toSet();
      phrases.assignAll(loadedPhrases);
      try {
        final Set<String> storedLearnedPhraseIds =
            await _learningProgressRepository.getLearnedPhraseIds(song.id);
        learnedPhraseIds.assignAll(
          storedLearnedPhraseIds.intersection(validPhraseIds),
        );
      } on Exception catch (error) {
        learnedPhraseIds.clear();
        progressErrorMessage.value =
            'Não foi possível carregar o progresso salvo: $error';
      }
      final int firstUnlearnedIndex = loadedPhrases.indexWhere(
        (Phrase phrase) => !learnedPhraseIds.contains(phrase.id),
      );
      currentIndex.value = firstUnlearnedIndex < 0 ? 0 : firstUnlearnedIndex;
      selectedWord.value = null;
    } on Exception catch (error) {
      errorMessage.value = 'Não foi possível carregar as frases: $error';
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> playReference() async {
    if (!canPlayReference) {
      return;
    }
    if (isPlaying.value) {
      await stopAudio();
      return;
    }

    final Phrase? phrase = currentPhrase;
    if (phrase == null) {
      return;
    }

    try {
      await _ttsService.stop();
    } on Exception catch (error) {
      if (!isClosed) {
        ttsErrorMessage.value =
            'Não foi possível interromper a pronúncia: $error';
      }
      return;
    }

    isPlaying.value = true;
    audioErrorMessage.value = null;
    ttsErrorMessage.value = null;
    try {
      await _audioPlayer.playAsset(
        phrase.audioAssetPath,
        speed: isSlowPlayback.value ? 0.75 : 1,
      );
    } on Exception catch (error) {
      if (!isClosed) {
        audioErrorMessage.value = 'Não foi possível reproduzir o áudio: $error';
      }
    } finally {
      if (!isClosed) {
        isPlaying.value = false;
      }
    }
  }

  Future<void> stopAudio() async {
    audioErrorMessage.value = null;
    try {
      await _audioPlayer.stop();
    } on Exception catch (error) {
      if (!isClosed) {
        audioErrorMessage.value =
            'Não foi possível interromper o áudio: $error';
      }
    } finally {
      if (!isClosed) {
        isPlaying.value = false;
      }
    }
  }

  Future<void> speakPhrase() async {
    if (isVoicePracticeBusy || isPlaying.value || isTtsPlaying.value) {
      return;
    }

    final Phrase? phrase = currentPhrase;
    if (phrase == null) {
      return;
    }

    isTtsPlaying.value = true;
    ttsErrorMessage.value = null;
    try {
      final String textToSpeak = _buildPhraseText(phrase);
      if (textToSpeak.isEmpty) {
        return;
      }
      await _ttsService.speakPhrase(
        textToSpeak,
        language: 'en-US',
        speed: _phraseTtsSpeechSpeed,
      );
    } on Exception catch (error) {
      if (!isClosed) {
        ttsErrorMessage.value =
            'Não foi possível reproduzir a pronúncia: $error';
      }
    } finally {
      if (!isClosed) {
        isTtsPlaying.value = false;
      }
    }
  }

  Future<void> speakWord(PhraseWord word) async {
    if (isVoicePracticeBusy || isPlaying.value || isTtsPlaying.value) {
      return;
    }

    isTtsPlaying.value = true;
    ttsErrorMessage.value = null;
    try {
      final String textToSpeak = word.standardForm.isEmpty
          ? word.original
          : word.standardForm;
      await _ttsService.speakPhrase(
        textToSpeak,
        language: 'en-US',
        speed: _wordTtsSpeechSpeed,
      );
    } on Exception catch (error) {
      if (!isClosed) {
        ttsErrorMessage.value =
            'Não foi possível reproduzir a pronúncia: $error';
      }
    } finally {
      if (!isClosed) {
        isTtsPlaying.value = false;
      }
    }
  }

  double get _phraseTtsSpeechSpeed => isSlowPhraseTtsPlayback.value
      ? PhraseTtsService.slowSpeed
      : PhraseTtsService.normalSpeed;

  double get _wordTtsSpeechSpeed => isSlowWordTtsPlayback.value
      ? PhraseTtsService.slowSpeed
      : PhraseTtsService.normalSpeed;

  void togglePhraseTtsSpeed() => isSlowPhraseTtsPlayback.toggle();

  void toggleWordTtsSpeed() => isSlowWordTtsPlayback.toggle();

  String _buildPhraseText(Phrase phrase) {
    if (phrase.words.isEmpty) {
      return phrase.original;
    }
    return phrase.words
        .where((PhraseWord word) => word.requiredForRecognition)
        .map(
          (PhraseWord word) =>
              word.standardForm.isEmpty ? word.original : word.standardForm,
        )
        .join(' ');
  }

  Future<void> moveToPhrase(int index) async {
    if (isVoicePracticeBusy ||
        index < 0 ||
        index >= phrases.length ||
        index == currentIndex.value ||
        !_canMoveTo(index)) {
      return;
    }

    audioErrorMessage.value = null;
    await stopAudio();
    await _ttsService.stop();
    if (isClosed) {
      return;
    }
    currentIndex.value = index;
    selectedWord.value = null;
    phraseAttemptResult.value = null;
    voiceTranscript.value = null;
    voiceErrorMessage.value = null;
    progressErrorMessage.value = null;
    ttsErrorMessage.value = null;
    voicePracticeStatus.value = VoicePracticeStatus.idle;
  }

  bool _canMoveTo(int index) {
    if (index < currentIndex.value ||
        learnedPhraseIds.contains(phrases[index].id)) {
      return true;
    }
    final Phrase? current = currentPhrase;
    return index == currentIndex.value + 1 &&
        current != null &&
        learnedPhraseIds.contains(current.id);
  }

  void selectWord(PhraseWord word) {
    selectedWord.value = word;
  }

  Future<void> startVoiceRecording() async {
    if (isVoicePracticeBusy) {
      return;
    }

    final Phrase? phrase = currentPhrase;
    if (phrase == null) {
      return;
    }

    voiceTranscript.value = null;
    voiceErrorMessage.value = null;
    phraseAttemptResult.value = null;
    hasDetectedVoice.value = false;
    progressErrorMessage.value = null;
    audioErrorMessage.value = null;
    voicePracticeStatus.value = VoicePracticeStatus.starting;
    await stopAudio();
    await _ttsService.stop();
    if (isClosed) {
      return;
    }
    if (audioErrorMessage.value != null) {
      voicePracticeStatus.value = VoicePracticeStatus.failed;
      voiceErrorMessage.value =
          'O áudio de referência não pôde ser interrompido. Tente novamente.';
      return;
    }

    try {
      final Duration referenceDuration = phrase.referenceDuration;
      void onAutoStop() => unawaited(finishVoiceRecording());
      if (_voicePracticeService is ContinuousVoicePracticeService) {
        await _voicePracticeService.startContinuousRecording(
          referenceDuration: referenceDuration,
          initialPrompt: _buildPhraseText(phrase),
          onPartialTranscript: _handlePartialTranscript,
          onVoiceStarted: () => hasDetectedVoice.value = true,
          onInterrupted: _handleRecordingInterruption,
          onAutoStop: onAutoStop,
        );
      } else {
        await _voicePracticeService.startRecording(
          referenceDuration: referenceDuration,
          onInterrupted: _handleRecordingInterruption,
          onAutoStop: onAutoStop,
        );
      }
      if (!isClosed &&
          voicePracticeStatus.value == VoicePracticeStatus.starting) {
        voicePracticeStatus.value = VoicePracticeStatus.recording;
      }
    } on VoicePracticeException catch (error) {
      _setVoicePracticeFailure(error.failure);
    } on Exception {
      _setVoicePracticeFailure(VoicePracticeFailure.recordingFailed);
    }
  }

  void _handlePartialTranscript(String transcript) {
    if (isClosed ||
        voicePracticeStatus.value != VoicePracticeStatus.recording ||
        voiceTranscript.value == transcript) {
      return;
    }

    voiceTranscript.value = transcript;
    final Phrase? phrase = currentPhrase;
    if (phrase != null) {
      phraseAttemptResult.value = _phraseAttemptEvaluator.evaluate(
        phrase: phrase,
        transcript: transcript,
        difficulty: currentDifficulty(),
        isFinal: false,
      );
    }
  }

  Future<void> finishVoiceRecording() async {
    if (voicePracticeStatus.value != VoicePracticeStatus.recording) {
      return;
    }

    voicePracticeStatus.value = VoicePracticeStatus.processing;
    voiceErrorMessage.value = null;
    try {
      final String transcript = await _voicePracticeService.stopAndTranscribe();
      if (!isClosed) {
        voiceTranscript.value = transcript;
        final Phrase? phrase = currentPhrase;
        if (phrase != null) {
          final PhraseAttemptResult result = _phraseAttemptEvaluator.evaluate(
            phrase: phrase,
            transcript: transcript,
            difficulty: currentDifficulty(),
          );
          phraseAttemptResult.value = result;
          if (result.isCorrect && !learnedPhraseIds.contains(phrase.id)) {
            try {
              await _learningProgressRepository.markPhraseLearned(
                song.id,
                phrase.id,
              );
              if (!isClosed) {
                learnedPhraseIds.add(phrase.id);
              }
            } on Exception catch (error) {
              _showProgressSaveError(error);
            } on StateError catch (error) {
              _showProgressSaveError(error);
            }
          }
        }
        if (!isClosed) {
          voicePracticeStatus.value = VoicePracticeStatus.completed;
        }
      }
    } on VoicePracticeException catch (error) {
      _setVoicePracticeFailure(error.failure);
    } on Exception {
      _setVoicePracticeFailure(VoicePracticeFailure.recognitionFailed);
    }
  }

  void _showProgressSaveError(Object error) {
    if (!isClosed) {
      progressErrorMessage.value =
          'A frase foi aprovada, mas não foi possível salvar o progresso: $error';
    }
  }

  Future<void> cancelVoiceRecording() async {
    if (voicePracticeStatus.value != VoicePracticeStatus.recording) {
      return;
    }

    try {
      await _voicePracticeService.cancelRecording();
      if (!isClosed) {
        voiceTranscript.value = null;
        hasDetectedVoice.value = false;
        voiceErrorMessage.value = null;
        phraseAttemptResult.value = null;
        progressErrorMessage.value = null;
        voicePracticeStatus.value = VoicePracticeStatus.idle;
      }
    } on Exception {
      _setVoicePracticeFailure(VoicePracticeFailure.recordingFailed);
    }
  }

  void _handleRecordingInterruption() {
    if (isClosed) {
      return;
    }
    _setVoicePracticeFailure(VoicePracticeFailure.interrupted);
  }

  void _setVoicePracticeFailure(VoicePracticeFailure failure) {
    if (isClosed) {
      return;
    }
    voiceTranscript.value = null;
    voicePracticeStatus.value = VoicePracticeStatus.failed;
    voiceErrorMessage.value = switch (failure) {
      VoicePracticeFailure.permissionDenied =>
        'Permita o acesso ao microfone nas configurações para gravar.',
      VoicePracticeFailure.silentAudio =>
        'Não detectamos voz. Tente falar ou cantar mais perto do microfone.',
      VoicePracticeFailure.interrupted =>
        'A gravação foi interrompida. Tente novamente.',
      VoicePracticeFailure.invalidRecording =>
        'A gravação não pôde ser lida. Tente novamente.',
      VoicePracticeFailure.recordingFailed =>
        'Não foi possível gravar o áudio. Verifique a permissão do microfone.',
      VoicePracticeFailure.recognitionFailed =>
        'Não foi possível reconhecer o áudio. Na primeira utilização, conecte-se à internet para baixar o modelo.',
    };
  }

  Future<void> toggleSlowPlayback() async {
    isSlowPlayback.toggle();
    if (!isPlaying.value) {
      return;
    }

    try {
      await _audioPlayer.setSpeed(isSlowPlayback.value ? 0.75 : 1);
    } on Exception catch (error) {
      if (!isClosed) {
        audioErrorMessage.value =
            'Não foi possível alterar a velocidade: $error';
      }
    }
  }
}

enum VoicePracticeStatus {
  idle,
  starting,
  recording,
  processing,
  completed,
  failed,
}
