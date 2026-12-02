part of 'learning_controller.dart';

extension LearningControllerVoicePractice on LearningController {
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
}
