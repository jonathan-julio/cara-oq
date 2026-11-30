import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/app_bottom_navigation_bar.dart';
import '../../domain/entities/phrase.dart';
import '../../domain/entities/recognition_difficulty.dart';
import '../../domain/services/phrase_attempt_evaluator.dart';
import '../controllers/learning_controller.dart';

class LearningPage extends GetView<LearningController> {
  const LearningPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: const AppBottomNavigationBar(),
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

class _IncorrectAttemptFeedback extends StatefulWidget {
  const _IncorrectAttemptFeedback({required this.result});

  final PhraseAttemptResult result;

  @override
  State<_IncorrectAttemptFeedback> createState() =>
      _IncorrectAttemptFeedbackState();
}

class _IncorrectAttemptFeedbackState extends State<_IncorrectAttemptFeedback> {
  Timer? _dismissTimer;
  Timer? _removeTimer;
  bool _isVisible = false;
  bool _isRemoved = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _showAndScheduleDismissal();
      }
    });
  }

  @override
  void didUpdateWidget(covariant _IncorrectAttemptFeedback oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.result != widget.result) {
      _showAndScheduleDismissal();
    }
  }

  @override
  void dispose() {
    _dismissTimer?.cancel();
    _removeTimer?.cancel();
    super.dispose();
  }

  void _showAndScheduleDismissal() {
    _dismissTimer?.cancel();
    _removeTimer?.cancel();
    setState(() {
      _isRemoved = false;
      _isVisible = true;
    });
    _dismissTimer = Timer(const Duration(seconds: 3), () {
      if (!mounted) {
        return;
      }
      setState(() => _isVisible = false);
      _removeTimer = Timer(const Duration(milliseconds: 280), () {
        if (mounted) {
          setState(() => _isRemoved = true);
        }
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isRemoved) {
      return const SizedBox.shrink();
    }

    final List<String> incorrectWords = widget.result.words
        .where(
          (PhraseWordEvaluation word) =>
              word.status == PhraseWordStatus.incorrect,
        )
        .map((PhraseWordEvaluation word) => word.word)
        .toList();

    return IgnorePointer(
      child: AnimatedSlide(
        offset: _isVisible ? Offset.zero : const Offset(0, -0.12),
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        child: AnimatedOpacity(
          opacity: _isVisible ? 1 : 0,
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOut,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surfaceRaised,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: AppColors.accent.withValues(alpha: 0.65),
              ),
              boxShadow: const <BoxShadow>[
                BoxShadow(
                  color: Color(0x66000000),
                  blurRadius: 20,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.error_outline_rounded,
                      color: AppColors.accent,
                      size: 20,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Tente novamente',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (incorrectWords.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Palavras incorretas: ${incorrectWords.join(', ')}',
                    style: const TextStyle(
                      color: AppColors.accent,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                if (widget.result.additionalWords.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Palavras adicionais: '
                    '${widget.result.additionalWords.join(', ')}',
                    style: const TextStyle(
                      color: AppColors.accent,
                      fontSize: 12,
                    ),
                  ),
                ],
                const SizedBox(height: 6),
                const Text(
                  'Confira as palavras destacadas em vermelho.',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 11),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PhraseCard extends StatelessWidget {
  const _PhraseCard({
    required this.songTitle,
    required this.artist,
    required this.phrase,
    required this.selectedWord,
    required this.attemptResult,
    required this.onWordSelected,
    required this.isSlowTtsPlayback,
    required this.onSpeakPhrase,
    required this.onToggleTtsSpeed,
  });

  final String songTitle;
  final String artist;
  final Phrase phrase;
  final PhraseWord? selectedWord;
  final PhraseAttemptResult? attemptResult;
  final ValueChanged<PhraseWord> onWordSelected;
  final bool isSlowTtsPlayback;
  final VoidCallback? onSpeakPhrase;
  final VoidCallback? onToggleTtsSpeed;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '$songTitle • $artist'.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: onSpeakPhrase,
                icon: const Icon(Icons.volume_up_rounded),
                tooltip: 'Ouvir pronúncia',
              ),
              _TtsSpeedControl(
                isSlow: isSlowTtsPlayback,
                onPressed: onToggleTtsSpeed,
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (phrase.words.isEmpty && attemptResult?.hasTranscript == true)
            Wrap(
              spacing: 4,
              runSpacing: 5,
              children: [
                for (final PhraseWordEvaluation word in attemptResult!.words)
                  Text(
                    word.word,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: _evaluationColor(word.status),
                      fontSize: 19,
                      height: 1.35,
                    ),
                  ),
              ],
            )
          else if (phrase.words.isEmpty)
            Text(
              phrase.original.isEmpty
                  ? 'Transcrição pendente de revisão manual.'
                  : phrase.original,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: AppColors.textPrimary,
                fontSize: 19,
                height: 1.35,
              ),
            )
          else
            Semantics(
              label: phrase.original,
              explicitChildNodes: true,
              child: Wrap(
                spacing: 4,
                runSpacing: 5,
                children: [
                  for (int index = 0; index < phrase.words.length; index++)
                    _PhraseWordButton(
                      word: phrase.words[index],
                      selected: selectedWord == phrase.words[index],
                      evaluation:
                          attemptResult?.hasTranscript == true &&
                              index < attemptResult!.words.length
                          ? attemptResult!.words[index]
                          : null,
                      onTap: () => onWordSelected(phrase.words[index]),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 18),
          const Divider(color: AppColors.outline, height: 1),
          const SizedBox(height: 14),
          Text(
            phrase.translation.isEmpty
                ? 'Tradução pendente de revisão manual.'
                : phrase.translation,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}

class _PhraseWordButton extends StatelessWidget {
  const _PhraseWordButton({
    required this.word,
    required this.selected,
    required this.evaluation,
    required this.onTap,
  });

  final PhraseWord word;
  final bool selected;
  final PhraseWordEvaluation? evaluation;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final PhraseWordStatus? evaluationStatus = evaluation?.status;
    final bool isOptional = !word.requiredForRecognition;
    return Semantics(
      button: true,
      label: isOptional
          ? '${word.original}: ${word.translation}. Vocalização opcional.'
          : '${word.original}: ${word.translation}',
      child: Material(
        color: selected
            ? AppColors.primary.withValues(alpha: 0.2)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
            child: Text(
              word.original,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: isOptional
                    ? AppColors.textMuted
                    : evaluationStatus == PhraseWordStatus.correct
                    ? AppColors.success
                    : evaluationStatus == PhraseWordStatus.incorrect
                    ? AppColors.accent
                    : selected
                    ? AppColors.primaryLight
                    : AppColors.textPrimary,
                fontSize: 19,
                height: 1.35,
                decoration: TextDecoration.underline,
                decorationStyle: isOptional
                    ? TextDecorationStyle.dotted
                    : TextDecorationStyle.solid,
                decorationColor: evaluationStatus != null
                    ? _evaluationColor(evaluationStatus)
                    : isOptional
                    ? AppColors.textMuted
                    : selected
                    ? AppColors.accent
                    : AppColors.primary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WordTranslationCard extends StatelessWidget {
  const _WordTranslationCard({
    required this.selectedWord,
    required this.hasWords,
    required this.isSlowTtsPlayback,
    required this.onToggleTtsSpeed,
    this.onSpeak,
  });

  final PhraseWord? selectedWord;
  final bool hasWords;
  final bool isSlowTtsPlayback;
  final VoidCallback? onToggleTtsSpeed;
  final VoidCallback? onSpeak;

  @override
  Widget build(BuildContext context) {
    final PhraseWord? word = selectedWord;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      decoration: BoxDecoration(
        color: AppColors.surfaceRaised,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.35)),
      ),
      child: word == null
          ? Text(
              hasWords
                  ? 'Toque em uma palavra para ver a tradução.'
                  : 'Palavras e traduções individuais pendentes de revisão.',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        word.original,
                        style: const TextStyle(
                          color: AppColors.primaryLight,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          onPressed: onSpeak,
                          icon: const Icon(Icons.volume_up_rounded),
                          iconSize: 20,
                          constraints: const BoxConstraints(),
                          padding: EdgeInsets.zero,
                          splashRadius: 20,
                          tooltip: 'Ouvir pronúncia',
                        ),
                        const SizedBox(width: 8),
                        _TtsSpeedControl(
                          isSlow: isSlowTtsPlayback,
                          onPressed: onToggleTtsSpeed,
                        ),
                      ],
                    ),
                  ],
                ),
                if (word.standardForm != word.original) ...[
                  const SizedBox(height: 3),
                  Text(
                    'Forma padronizada: ${word.standardForm}',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
                const SizedBox(height: 3),
                Text(
                  word.translation.isEmpty
                      ? 'Tradução pendente de revisão manual.'
                      : word.translation,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
    );
  }
}

class _AudioControls extends StatelessWidget {
  const _AudioControls({
    required this.isPlaying,
    required this.isSlowPlayback,
    required this.onPlay,
    required this.onToggleSpeed,
  });

  final bool isPlaying;
  final bool isSlowPlayback;
  final VoidCallback? onPlay;
  final VoidCallback? onToggleSpeed;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 6, 22, 10),
      child: Row(
        children: [
          Expanded(
            child: FilledButton.icon(
              onPressed: onPlay,
              icon: Icon(
                isPlaying ? Icons.stop_rounded : Icons.volume_up_rounded,
              ),
              label: Text(isPlaying ? 'Parar áudio' : 'Ouvir áudio'),
            ),
          ),
          const SizedBox(width: 10),
          if (isSlowPlayback)
            FilledButton.tonal(
              onPressed: onToggleSpeed,
              child: const Text('0,75x'),
            )
          else
            OutlinedButton(
              onPressed: onToggleSpeed,
              child: const Text('0,75x'),
            ),
        ],
      ),
    );
  }
}

class _TtsSpeedControl extends StatelessWidget {
  const _TtsSpeedControl({required this.isSlow, required this.onPressed});

  final bool isSlow;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Velocidade da pronúncia',
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 32),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          visualDensity: VisualDensity.compact,
        ),
        child: Text(isSlow ? '0,5x' : '1x'),
      ),
    );
  }
}

class _VoicePracticeControls extends StatelessWidget {
  const _VoicePracticeControls({
    required this.status,
    required this.hasDetectedVoice,
    required this.attemptResult,
    required this.errorMessage,
    required this.difficulty,
    required this.isFirstStageComplete,
    required this.canAdvance,
    required this.onStart,
    required this.onCancel,
    required this.onRepeat,
    required this.onNext,
  });

  final VoicePracticeStatus status;
  final bool hasDetectedVoice;
  final PhraseAttemptResult? attemptResult;
  final String? errorMessage;
  final RecognitionDifficulty difficulty;
  final bool isFirstStageComplete;
  final bool canAdvance;
  final VoidCallback onStart;
  final VoidCallback onCancel;
  final VoidCallback onRepeat;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final bool isRecording = status == VoicePracticeStatus.recording;
    final bool isStarting = status == VoicePracticeStatus.starting;
    final bool isProcessing = status == VoicePracticeStatus.processing;
    final bool isBusy = isStarting || isProcessing;
    final bool isCompleted = status == VoicePracticeStatus.completed;
    final bool isFailed = status == VoicePracticeStatus.failed;
    final PhraseAttemptResult? result = attemptResult;

    return Column(
      children: [
        SizedBox(
          width: 62,
          height: 62,
          child: isRecording
              ? const Center(child: _RecordingWaveform())
              : isBusy
              ? const Center(
                  child: CircularProgressIndicator(
                    color: AppColors.primary,
                    strokeWidth: 3,
                  ),
                )
              : IconButton.filled(
                  onPressed: onStart,
                  tooltip: 'Iniciar gravação',
                  icon: const Icon(Icons.mic_none_rounded, size: 28),
                ),
        ),
        const SizedBox(height: 5),
        Text(
          isRecording
              ? hasDetectedVoice
                    ? 'Ouvindo…'
                    : 'Gravando…'
              : isStarting
              ? 'Preparando microfone…'
              : isProcessing
              ? 'Processando…'
              : isCompleted
              ? result?.isCorrect == true && isFirstStageComplete
                    ? 'Primeira etapa concluída!'
                    : result?.isCorrect == true
                    ? 'Frase correta!'
                    : 'Tentativa finalizada'
              : isFailed
              ? 'Não foi possível concluir'
              : 'Repetir',
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 2),
        if (isRecording)
          Column(
            children: [
              TextButton(
                onPressed: onCancel,
                child: const Text('Cancelar gravação'),
              ),
            ],
          )
        else if (isCompleted && result?.isCorrect == true)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.check_circle_outline_rounded,
                color: AppColors.success,
                size: 20,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  'Frase correta!',
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          )
        else
          Text(
            isStarting
                ? 'Aguardando permissão do microfone.'
                : isProcessing
                ? 'Na primeira vez, o modelo será baixado.'
                : isCompleted
                ? result?.hasTranscript == false
                      ? 'Não reconhecemos palavras. Grave novamente.'
                      : 'Transcrição analisada.'
                : isFailed
                ? (errorMessage ?? 'Tente gravar novamente.')
                : 'Toque para gravar sua voz.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: isFailed ? AppColors.accent : AppColors.textMuted,
              fontSize: 10,
            ),
          ),
        if (isCompleted && result?.isCorrect == true) ...[
          const SizedBox(height: 2),
          Text(
            'Aprovada no nível ${difficulty.label.toLowerCase()}'
            '${isFirstStageComplete ? '. Você alcançou 50% da música.' : '.'}',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 10),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onRepeat,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Praticar novamente'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: canAdvance ? onNext : null,
                    icon: const Icon(Icons.arrow_forward_rounded),
                    label: const Text('Próxima frase'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

Color _evaluationColor(PhraseWordStatus status) => switch (status) {
  PhraseWordStatus.correct => AppColors.success,
  PhraseWordStatus.incorrect => AppColors.accent,
  PhraseWordStatus.optional => AppColors.textMuted,
  PhraseWordStatus.unassessed => AppColors.textPrimary,
};

class _RecordingWaveform extends StatefulWidget {
  const _RecordingWaveform();

  @override
  State<_RecordingWaveform> createState() => _RecordingWaveformState();
}

class _RecordingWaveformState extends State<_RecordingWaveform>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    duration: const Duration(milliseconds: 650),
    vsync: this,
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (BuildContext context, Widget? child) => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List<Widget>.generate(5, (int index) {
          final double phase = _controller.value * math.pi * 2 + index * 0.8;
          final double height = 8 + math.sin(phase).abs() * 20;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Container(
              width: 3,
              height: height,
              decoration: BoxDecoration(
                color: AppColors.accent,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _PhraseNavigation extends StatelessWidget {
  const _PhraseNavigation({
    required this.index,
    required this.count,
    required this.canGoBack,
    required this.canGoForward,
    required this.onPrevious,
    required this.onNext,
  });

  final int index;
  final int count;
  final bool canGoBack;
  final bool canGoForward;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final String lastPhraseLabel = index == count - 1
        ? 'Última frase'
        : 'Próxima';
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          TextButton.icon(
            onPressed: canGoBack ? onPrevious : null,
            icon: const Icon(Icons.chevron_left_rounded),
            label: const Text('Anterior'),
          ),
          TextButton.icon(
            onPressed: canGoForward ? onNext : null,
            iconAlignment: IconAlignment.end,
            icon: const Icon(Icons.chevron_right_rounded),
            label: Text(lastPhraseLabel),
          ),
        ],
      ),
    );
  }
}

class _PhraseLoadError extends StatelessWidget {
  const _PhraseLoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Tentar novamente'),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoPhrases extends StatelessWidget {
  const _NoPhrases();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          'Esta música ainda não tem frases disponíveis.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.textSecondary),
        ),
      ),
    );
  }
}
