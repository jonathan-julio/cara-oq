import 'package:cara_oq/modules/music/domain/entities/phrase.dart';
import 'package:cara_oq/modules/music/domain/services/phrase_attempt_evaluator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const WordAlignmentPhraseAttemptEvaluator evaluator =
      WordAlignmentPhraseAttemptEvaluator();
  const Phrase phrase = Phrase(
    id: 'phrase',
    order: 1,
    original: 'I am here now.',
    translation: '',
    words: <PhraseWord>[
      PhraseWord(original: 'I', translation: ''),
      PhraseWord(original: 'am', translation: ''),
      PhraseWord(original: 'here', translation: ''),
      PhraseWord(original: 'now.', translation: ''),
    ],
    audioAssetPath: '',
  );

  test('accepts capitalization and punctuation differences', () {
    final PhraseAttemptResult result = evaluator.evaluate(
      phrase: phrase,
      transcript: 'I, AM here NOW!',
    );

    expect(result.isCorrect, isTrue);
    expect(
      result.words.map((PhraseWordEvaluation word) => word.status),
      everyElement(PhraseWordStatus.correct),
    );
  });

  test('aligns an omission without marking following words incorrect', () {
    final PhraseAttemptResult result = evaluator.evaluate(
      phrase: phrase,
      transcript: 'I here now',
    );

    expect(result.words[0].status, PhraseWordStatus.correct);
    expect(result.words[1].status, PhraseWordStatus.incorrect);
    expect(result.words[2].status, PhraseWordStatus.correct);
    expect(result.words[3].status, PhraseWordStatus.correct);
    expect(result.additionalWords, isEmpty);
    expect(result.isCorrect, isFalse);
  });

  test('marks a substitution and keeps later words aligned', () {
    final PhraseAttemptResult result = evaluator.evaluate(
      phrase: phrase,
      transcript: 'I was here now',
    );

    expect(result.words[0].status, PhraseWordStatus.correct);
    expect(result.words[1].status, PhraseWordStatus.incorrect);
    expect(result.words[2].status, PhraseWordStatus.correct);
    expect(result.words[3].status, PhraseWordStatus.correct);
    expect(result.additionalWords, isEmpty);
  });

  test('normalizes contractions to their expanded form', () {
    const Phrase contractedPhrase = Phrase(
      id: 'contracted',
      order: 1,
      original: "You're here.",
      translation: '',
      words: <PhraseWord>[
        PhraseWord(original: 'You', translation: ''),
        PhraseWord(original: 'are', translation: ''),
        PhraseWord(original: 'here.', translation: ''),
      ],
      audioAssetPath: '',
    );

    final PhraseAttemptResult result = evaluator.evaluate(
      phrase: contractedPhrase,
      transcript: "YOU'RE HERE!",
    );

    expect(result.isCorrect, isTrue);
  });

  test('accepts registered single-word and multi-word alternatives', () {
    const Phrase aliases = Phrase(
      id: 'aliases',
      order: 1,
      original: "Babydoll, I'm waitin' 'cause I wanna go.",
      translation: '',
      words: <PhraseWord>[
        PhraseWord(
          original: 'babydoll,',
          standardForm: 'baby doll',
          acceptedForms: <String>['babydoll', 'baby doll'],
          translation: '',
        ),
        PhraseWord(original: "I'm", translation: ''),
        PhraseWord(
          original: "waitin'",
          standardForm: 'waiting',
          acceptedForms: <String>["waitin'", 'waitin', 'waiting'],
          translation: '',
        ),
        PhraseWord(
          original: "'cause",
          standardForm: 'because',
          acceptedForms: <String>["'cause", 'cause', 'because'],
          translation: '',
        ),
        PhraseWord(original: 'I', translation: ''),
        PhraseWord(
          original: 'wanna',
          standardForm: 'want to',
          acceptedForms: <String>['wanna', 'want to'],
          translation: '',
        ),
        PhraseWord(original: 'go.', translation: ''),
      ],
      audioAssetPath: '',
    );

    for (final String transcript in <String>[
      "baby doll I'm waiting because I want to go",
      "babydoll I'm waitin' 'cause I wanna go",
    ]) {
      final PhraseAttemptResult result = evaluator.evaluate(
        phrase: aliases,
        transcript: transcript,
      );

      expect(result.isCorrect, isTrue, reason: transcript);
      expect(
        result.words.map((PhraseWordEvaluation word) => word.status),
        everyElement(PhraseWordStatus.correct),
        reason: transcript,
      );
    }
  });

  test('accepts only the listed equivalents, not semantic guesses', () {
    const PhraseWord babydoll = PhraseWord(
      original: 'babydoll',
      standardForm: 'baby doll',
      acceptedForms: <String>['baby doll'],
      translation: '',
    );
    const Phrase phraseWithAlias = Phrase(
      id: 'strict-alias',
      order: 1,
      original: 'babydoll',
      translation: '',
      words: <PhraseWord>[babydoll],
      audioAssetPath: '',
    );

    final PhraseAttemptResult result = evaluator.evaluate(
      phrase: phraseWithAlias,
      transcript: 'baby sister',
    );

    expect(result.isCorrect, isFalse);
    expect(result.words.single.status, PhraseWordStatus.incorrect);
  });

  test(
    'optional vocalizations may be omitted or spoken without shifting words',
    () {
      const Phrase phraseWithOptionalVocalization = Phrase(
        id: 'optional-vocalization',
        order: 1,
        original: 'I (ooh) can go.',
        translation: '',
        words: <PhraseWord>[
          PhraseWord(original: 'I', translation: ''),
          PhraseWord(
            original: 'ooh',
            standardForm: 'ooh',
            acceptedForms: <String>['ooh', 'oh'],
            requiredForRecognition: false,
            translation: '',
          ),
          PhraseWord(original: 'can', translation: ''),
          PhraseWord(original: 'go.', translation: ''),
        ],
        audioAssetPath: '',
      );

      for (final String transcript in <String>[
        'I can go',
        'I ooh can go',
        'ooh I can go',
      ]) {
        final PhraseAttemptResult result = evaluator.evaluate(
          phrase: phraseWithOptionalVocalization,
          transcript: transcript,
        );

        expect(result.isCorrect, isTrue, reason: transcript);
        expect(result.words[1].status, PhraseWordStatus.optional);
        expect(result.words[2].status, PhraseWordStatus.correct);
        expect(result.words[3].status, PhraseWordStatus.correct);
        expect(result.additionalWords, isEmpty);
      }
    },
  );

  test('optional repeated words do not remove required occurrences', () {
    const Phrase repeatedWords = Phrase(
      id: 'repeated-words',
      order: 1,
      original: 'Never say never (never, never, never)',
      translation: '',
      words: <PhraseWord>[
        PhraseWord(original: 'Never', translation: ''),
        PhraseWord(original: 'say', translation: ''),
        PhraseWord(original: 'never', translation: ''),
        PhraseWord(
          original: 'never',
          requiredForRecognition: false,
          translation: '',
        ),
        PhraseWord(
          original: 'never',
          requiredForRecognition: false,
          translation: '',
        ),
        PhraseWord(
          original: 'never',
          requiredForRecognition: false,
          translation: '',
        ),
      ],
      audioAssetPath: '',
    );

    for (final String transcript in <String>[
      'Never say never',
      'Never say never never never never',
    ]) {
      final PhraseAttemptResult result = evaluator.evaluate(
        phrase: repeatedWords,
        transcript: transcript,
      );

      expect(result.isCorrect, isTrue, reason: transcript);
      expect(result.words[0].status, PhraseWordStatus.correct);
      expect(result.words[1].status, PhraseWordStatus.correct);
      expect(result.words[2].status, PhraseWordStatus.correct);
      expect(
        result.words.skip(3).map((PhraseWordEvaluation word) => word.status),
        everyElement(PhraseWordStatus.optional),
      );
    }
  });

  test('still requires all non-optional words', () {
    const Phrase phraseWithOptionalVocalization = Phrase(
      id: 'required-words',
      order: 1,
      original: 'I (ooh) can go.',
      translation: '',
      words: <PhraseWord>[
        PhraseWord(original: 'I', translation: ''),
        PhraseWord(
          original: 'ooh',
          requiredForRecognition: false,
          translation: '',
        ),
        PhraseWord(original: 'can', translation: ''),
        PhraseWord(original: 'go.', translation: ''),
      ],
      audioAssetPath: '',
    );

    final PhraseAttemptResult result = evaluator.evaluate(
      phrase: phraseWithOptionalVocalization,
      transcript: 'I go',
    );

    expect(result.isCorrect, isFalse);
    expect(result.words[0].status, PhraseWordStatus.correct);
    expect(result.words[1].status, PhraseWordStatus.optional);
    expect(result.words[2].status, PhraseWordStatus.incorrect);
    expect(result.words[3].status, PhraseWordStatus.correct);
  });

  test('reports additional recognized words separately', () {
    final PhraseAttemptResult result = evaluator.evaluate(
      phrase: phrase,
      transcript: 'I really am here now',
    );

    expect(
      result.words.every(
        (PhraseWordEvaluation word) => word.status == PhraseWordStatus.correct,
      ),
      isTrue,
    );
    expect(result.additionalWords, <String>['really']);
    expect(result.isCorrect, isFalse);
  });

  test('does not assess words when the transcript is empty', () {
    final PhraseAttemptResult result = evaluator.evaluate(
      phrase: phrase,
      transcript: '  !!! ',
    );

    expect(result.hasTranscript, isFalse);
    expect(result.isCorrect, isFalse);
    expect(result.additionalWords, isEmpty);
    expect(
      result.words.map((PhraseWordEvaluation word) => word.status),
      everyElement(PhraseWordStatus.unassessed),
    );
  });
}
