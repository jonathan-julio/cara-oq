part of '../learning_page.dart';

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
