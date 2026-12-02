part of '../learning_page.dart';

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
