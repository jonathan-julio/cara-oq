part of '../learning_page.dart';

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
