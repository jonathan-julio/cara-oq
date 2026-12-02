import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/constants/app_colors.dart';
import '../../domain/entities/phrase.dart';
import '../../domain/entities/recognition_difficulty.dart';
import '../../domain/services/phrase_attempt_evaluator.dart';
import '../controllers/learning_controller.dart';

part 'learning/feedback.dart';
part 'learning/phrase_cards.dart';
part 'learning/controls.dart';
part 'learning/navigation.dart';

class LearningPage extends GetView<LearningController> {
  const LearningPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Aprendendo frase'),
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          );
        }

        final String? error = controller.errorMessage.value;
        if (error != null) {
          return _PhraseLoadError(
            message: error,
            onRetry: controller.loadPhrases,
          );
        }

        final Phrase? phrase = controller.currentPhrase;
        if (phrase == null) {
          return const _NoPhrases();
        }

        return SafeArea(
          top: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 14, 22, 12),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'Prática de frase',
                        style: TextStyle(
                          color: AppColors.primaryLight,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${controller.currentIndex.value + 1} / ${controller.phrases.length}',
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (controller.voicePracticeStatus.value ==
                              VoicePracticeStatus.completed &&
                          controller.phraseAttemptResult.value?.hasTranscript ==
                              true &&
                          controller.phraseAttemptResult.value?.isCorrect ==
                              false) ...[
                        _IncorrectAttemptFeedback(
                          result: controller.phraseAttemptResult.value!,
                        ),
                        const SizedBox(height: 12),
                      ],
                      _PhraseCard(
                        songTitle: controller.song.title,
                        artist: controller.song.artist,
                        phrase: phrase,
                        selectedWord: controller.selectedWord.value,
                        attemptResult: controller.phraseAttemptResult.value,
                        onWordSelected: controller.selectWord,
                        isSlowTtsPlayback:
                            controller.isSlowPhraseTtsPlayback.value,
                        onSpeakPhrase: controller.canPlayReference
                            ? controller.speakPhrase
                            : null,
                        onToggleTtsSpeed: controller.canPlayReference
                            ? controller.togglePhraseTtsSpeed
                            : null,
                      ),
                      const SizedBox(height: 12),
                      _WordTranslationCard(
                        selectedWord: controller.selectedWord.value,
                        hasWords: phrase.words.isNotEmpty,
                        isSlowTtsPlayback:
                            controller.isSlowWordTtsPlayback.value,
                        onToggleTtsSpeed: controller.canPlayReference
                            ? controller.toggleWordTtsSpeed
                            : null,
                        onSpeak: controller.selectedWord.value != null
                            ? () => controller.speakWord(
                                controller.selectedWord.value!,
                              )
                            : null,
                      ),
                    ],
                  ),
                ),
              ),
              _AudioControls(
                isPlaying: controller.isPlaying.value,
                isSlowPlayback: controller.isSlowPlayback.value,
                onPlay: controller.canPlayReference
                    ? controller.playReference
                    : null,
                onToggleSpeed: controller.canPlayReference
                    ? controller.toggleSlowPlayback
                    : null,
              ),
              if (controller.audioErrorMessage.value case final String error)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 4,
                  ),
                  child: Text(
                    error,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.accent,
                      fontSize: 12,
                    ),
                  ),
                ),
              if (controller.ttsErrorMessage.value case final String error)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 4,
                  ),
                  child: Text(
                    error,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.accent,
                      fontSize: 12,
                    ),
                  ),
                ),
              if (controller.progressErrorMessage.value case final String error)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 4,
                  ),
                  child: Text(
                    error,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.accent,
                      fontSize: 12,
                    ),
                  ),
                ),
              _VoicePracticeControls(
                status: controller.voicePracticeStatus.value,
                hasDetectedVoice: controller.hasDetectedVoice.value,
                attemptResult: controller.phraseAttemptResult.value,
                errorMessage: controller.voiceErrorMessage.value,
                difficulty: controller.recognitionDifficulty,
                isFirstStageComplete: controller.isFirstStageComplete,
                canAdvance:
                    controller.canGoForward && !controller.isVoicePracticeBusy,
                onStart: controller.startVoiceRecording,
                onCancel: controller.cancelVoiceRecording,
                onRepeat: controller.startVoiceRecording,
                onNext: () =>
                    controller.moveToPhrase(controller.currentIndex.value + 1),
              ),
              if (controller.voicePracticeStatus.value !=
                      VoicePracticeStatus.completed ||
                  controller.phraseAttemptResult.value?.isCorrect != true)
                _PhraseNavigation(
                  index: controller.currentIndex.value,
                  count: controller.phrases.length,
                  canGoBack:
                      controller.canGoBack && !controller.isVoicePracticeBusy,
                  canGoForward:
                      controller.canGoForward &&
                      !controller.isVoicePracticeBusy,
                  onPrevious: () => controller.moveToPhrase(
                    controller.currentIndex.value - 1,
                  ),
                  onNext: () => controller.moveToPhrase(
                    controller.currentIndex.value + 1,
                  ),
                ),
            ],
          ),
        );
      }),
    );
  }
}
