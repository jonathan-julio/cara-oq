import '../entities/phrase.dart';
import '../entities/recognition_difficulty.dart';

abstract interface class PhraseAttemptEvaluator {
  PhraseAttemptResult evaluate({
    required Phrase phrase,
    required String transcript,
    RecognitionDifficulty difficulty = RecognitionDifficulty.easy,
    bool isFinal = true,
  });
}

class WordAlignmentPhraseAttemptEvaluator implements PhraseAttemptEvaluator {
  const WordAlignmentPhraseAttemptEvaluator();

  static const Map<String, List<String>> _contractions = <String, List<String>>{
    "ain't": <String>['is', 'not'],
    "aren't": <String>['are', 'not'],
    "can't": <String>['can', 'not'],
    'cannot': <String>['can', 'not'],
    "couldn't": <String>['could', 'not'],
    "didn't": <String>['did', 'not'],
    "doesn't": <String>['does', 'not'],
    "don't": <String>['do', 'not'],
    "hadn't": <String>['had', 'not'],
    "hasn't": <String>['has', 'not'],
    "haven't": <String>['have', 'not'],
    "he'd": <String>['he', 'would'],
    "he'll": <String>['he', 'will'],
    "he's": <String>['he', 'is'],
    "i'd": <String>['i', 'would'],
    "i'll": <String>['i', 'will'],
    "i'm": <String>['i', 'am'],
    "i've": <String>['i', 'have'],
    "isn't": <String>['is', 'not'],
    "it'll": <String>['it', 'will'],
    "it's": <String>['it', 'is'],
    "let's": <String>['let', 'us'],
    "mustn't": <String>['must', 'not'],
    "shan't": <String>['shall', 'not'],
    "she'd": <String>['she', 'would'],
    "she'll": <String>['she', 'will'],
    "she's": <String>['she', 'is'],
    "shouldn't": <String>['should', 'not'],
    "that's": <String>['that', 'is'],
    "there's": <String>['there', 'is'],
    "they'd": <String>['they', 'would'],
    "they'll": <String>['they', 'will'],
    "they're": <String>['they', 'are'],
    "they've": <String>['they', 'have'],
    "wasn't": <String>['was', 'not'],
    "we'd": <String>['we', 'would'],
    "we'll": <String>['we', 'will'],
    "we're": <String>['we', 'are'],
    "we've": <String>['we', 'have'],
    "weren't": <String>['were', 'not'],
    "what's": <String>['what', 'is'],
    "who's": <String>['who', 'is'],
    "won't": <String>['will', 'not'],
    "wouldn't": <String>['would', 'not'],
    "you're": <String>['you', 'are'],
    "you'd": <String>['you', 'would'],
    "you'll": <String>['you', 'will'],
    "you've": <String>['you', 'have'],
  };

  @override
  PhraseAttemptResult evaluate({
    required Phrase phrase,
    required String transcript,
    RecognitionDifficulty difficulty = RecognitionDifficulty.easy,
    bool isFinal = true,
  }) {
    final List<String> displayedWords = phrase.words.isEmpty
        ? _splitWords(phrase.original)
        : phrase.words.map((PhraseWord word) => word.original).toList();
    final List<_ExpectedWord> expected = <_ExpectedWord>[];
    final List<List<String>> optionalForms = <List<String>>[];
    if (phrase.words.isEmpty) {
      for (int wordIndex = 0; wordIndex < displayedWords.length; wordIndex++) {
        expected.add(
          _ExpectedWord(
            wordIndex: wordIndex,
            alternatives: <List<String>>[_normalize(displayedWords[wordIndex])],
          ),
        );
      }
    } else {
      for (int wordIndex = 0; wordIndex < phrase.words.length; wordIndex++) {
        final PhraseWord word = phrase.words[wordIndex];
        final List<List<String>> alternatives = _uniqueForms(
          <String>[
            word.original,
            word.standardForm,
            ...word.acceptedForms,
          ].map(_normalize).where((List<String> tokens) => tokens.isNotEmpty),
        );
        if (word.requiredForRecognition) {
          expected.add(
            _ExpectedWord(wordIndex: wordIndex, alternatives: alternatives),
          );
        } else {
          optionalForms.addAll(alternatives);
        }
      }
    }

    final List<String> recognizedBeforeOptional = _normalize(transcript);
    if (recognizedBeforeOptional.isEmpty) {
      return PhraseAttemptResult(
        hasTranscript: false,
        words: displayedWords
            .map(
              (String word) => PhraseWordEvaluation(
                word: word,
                status: PhraseWordStatus.unassessed,
              ),
            )
            .toList(),
        additionalWords: const <String>[],
      );
    }

    final List<String> recognized = _removeOptionalForms(
      recognizedBeforeOptional,
      optionalForms,
      _requiredTokenBudget(expected),
    );
    final int expectedLength = expected.length;
    final int recognizedLength = recognized.length;
    final List<List<int>> costs = List<List<int>>.generate(
      expectedLength + 1,
      (_) => List<int>.filled(recognizedLength + 1, 0),
    );
    final List<List<_AlignmentOperation?>> operations =
        List<List<_AlignmentOperation?>>.generate(
          expectedLength + 1,
          (_) => List<_AlignmentOperation?>.filled(recognizedLength + 1, null),
        );
    final List<List<int>> matchedLengths = List<List<int>>.generate(
      expectedLength + 1,
      (_) => List<int>.filled(recognizedLength + 1, 0),
    );
    for (int i = expectedLength; i >= 0; i--) {
      for (int j = recognizedLength; j >= 0; j--) {
        if (i == expectedLength) {
          costs[i][j] = recognizedLength - j;
          if (j < recognizedLength) {
            operations[i][j] = _AlignmentOperation.additional;
          }
          continue;
        }
        if (j == recognizedLength) {
          costs[i][j] = costs[i + 1][j] + 1;
          operations[i][j] = _AlignmentOperation.missing;
          continue;
        }

        int bestCost = costs[i + 1][j] + 1;
        _AlignmentOperation bestOperation = _AlignmentOperation.missing;
        int bestMatchLength = 0;
        for (final List<String> alternative in expected[i].alternatives) {
          if (_matchesAt(recognized, j, alternative)) {
            final int matchCost = costs[i + 1][j + alternative.length];
            if (matchCost <= bestCost) {
              bestCost = matchCost;
              bestOperation = _AlignmentOperation.match;
              bestMatchLength = alternative.length;
            }
          } else if (alternative.length == 1 &&
              j + 1 <= recognizedLength &&
              _isAcceptedWord(recognized[j], alternative.single, difficulty)) {
            final int matchCost = costs[i + 1][j + 1];
            if (matchCost <= bestCost) {
              bestCost = matchCost;
              bestOperation = _AlignmentOperation.match;
              bestMatchLength = 1;
            }
          }
        }
        final int substitutionCost = costs[i + 1][j + 1] + 1;
        if (substitutionCost < bestCost) {
          bestCost = substitutionCost;
          bestOperation = _AlignmentOperation.substitute;
        }
        final int additionalCost = costs[i][j + 1] + 1;
        if (additionalCost < bestCost) {
          bestCost = additionalCost;
          bestOperation = _AlignmentOperation.additional;
        }
        costs[i][j] = bestCost;
        operations[i][j] = bestOperation;
        matchedLengths[i][j] = bestMatchLength;
      }
    }

    final List<bool> correctWords = List<bool>.filled(
      displayedWords.length,
      false,
    );
    final List<String> additionalWords = <String>[];
    int i = 0;
    int j = 0;
    while (i < expectedLength || j < recognizedLength) {
      switch (operations[i][j]!) {
        case _AlignmentOperation.match:
          correctWords[expected[i].wordIndex] = true;
          j += matchedLengths[i][j];
          i++;
        case _AlignmentOperation.missing:
          i++;
        case _AlignmentOperation.substitute:
          i++;
          j++;
        case _AlignmentOperation.additional:
          if (isFinal) {
            additionalWords.add(recognized[j]);
          }
          j++;
      }
    }

    final List<PhraseWordEvaluation> wordResults = <PhraseWordEvaluation>[
      for (int wordIndex = 0; wordIndex < displayedWords.length; wordIndex++)
        PhraseWordEvaluation(
          word: displayedWords[wordIndex],
          status:
              phrase.words.isNotEmpty &&
                  !phrase.words[wordIndex].requiredForRecognition
              ? PhraseWordStatus.optional
              : correctWords[wordIndex]
              ? PhraseWordStatus.correct
              : isFinal
              ? PhraseWordStatus.incorrect
              : PhraseWordStatus.unassessed,
        ),
    ];
    final int correctCount = expected
        .where((_ExpectedWord word) => correctWords[word.wordIndex])
        .length;
    final double accuracy =
        correctCount / (expectedLength + additionalWords.length);
    final bool isCorrect = isFinal && accuracy >= difficulty.minimumAccuracy;

    return PhraseAttemptResult(
      hasTranscript: true,
      words: wordResults,
      additionalWords: additionalWords,
      isCorrect: isCorrect,
      accuracy: accuracy,
    );
  }

  static bool _isAcceptedWord(
    String recognized,
    String expected,
    RecognitionDifficulty difficulty,
  ) {
    if (recognized == expected) {
      return true;
    }
    if (difficulty == RecognitionDifficulty.hard) {
      return false;
    }
    final double similarity =
        1 -
        _editDistance(recognized, expected) /
            (recognized.length > expected.length
                ? recognized.length
                : expected.length);
    return similarity >= difficulty.minimumWordSimilarity ||
        (similarity >= difficulty.minimumPhoneticSimilarity &&
            _phoneticCode(recognized) == _phoneticCode(expected));
  }

  static int _editDistance(String first, String second) {
    final List<int> previous = List<int>.generate(
      second.length + 1,
      (int index) => index,
    );
    for (int i = 1; i <= first.length; i++) {
      final List<int> current = List<int>.filled(second.length + 1, 0)..[0] = i;
      for (int j = 1; j <= second.length; j++) {
        current[j] = <int>[
          current[j - 1] + 1,
          previous[j] + 1,
          previous[j - 1] + (first[i - 1] == second[j - 1] ? 0 : 1),
        ].reduce((int left, int right) => left < right ? left : right);
      }
      previous.setAll(0, current);
    }
    return previous.last;
  }

  static String _phoneticCode(String word) {
    if (word.isEmpty) {
      return '';
    }
    final String first = word[0];
    final String encoded = word
        .substring(1)
        .replaceAll(RegExp('[bfpv]'), '1')
        .replaceAll(RegExp('[cgjkqsxz]'), '2')
        .replaceAll(RegExp('[dt]'), '3')
        .replaceAll(RegExp('l'), '4')
        .replaceAll(RegExp('[mn]'), '5')
        .replaceAll(RegExp('r'), '6')
        .replaceAll(RegExp('[aeiouhw-y]'), '');
    final String collapsed = encoded.replaceAll(RegExp(r'(.)\1+'), r'$1');
    return (first + collapsed).padRight(4, '0').substring(0, 4);
  }

  static List<List<String>> _uniqueForms(Iterable<List<String>> forms) {
    final Map<String, List<String>> unique = <String, List<String>>{};
    for (final List<String> form in forms) {
      unique.putIfAbsent(form.join('\u0000'), () => form);
    }
    return unique.values.toList(growable: false);
  }

  static Map<String, int> _requiredTokenBudget(List<_ExpectedWord> expected) {
    final Map<String, int> budget = <String, int>{};
    for (final _ExpectedWord word in expected) {
      final Map<String, int> wordBudget = <String, int>{};
      for (final List<String> alternative in word.alternatives) {
        final Map<String, int> counts = <String, int>{};
        for (final String token in alternative) {
          counts.update(token, (int count) => count + 1, ifAbsent: () => 1);
        }
        for (final MapEntry<String, int> entry in counts.entries) {
          final int current = wordBudget[entry.key] ?? 0;
          if (entry.value > current) {
            wordBudget[entry.key] = entry.value;
          }
        }
      }
      for (final MapEntry<String, int> entry in wordBudget.entries) {
        budget.update(
          entry.key,
          (int count) => count + entry.value,
          ifAbsent: () => entry.value,
        );
      }
    }
    return budget;
  }

  static bool _matchesAt(
    List<String> recognized,
    int start,
    List<String> alternative,
  ) {
    if (alternative.isEmpty || start + alternative.length > recognized.length) {
      return false;
    }
    for (int index = 0; index < alternative.length; index++) {
      if (recognized[start + index] != alternative[index]) {
        return false;
      }
    }
    return true;
  }

  static List<String> _removeOptionalForms(
    List<String> recognized,
    List<List<String>> optionalForms,
    Map<String, int> requiredTokenBudget,
  ) {
    final List<List<String>> forms = _uniqueForms(optionalForms)
      ..sort(
        (List<String> first, List<String> second) =>
            second.length.compareTo(first.length),
      );
    final List<String> filtered = <String>[];
    final Map<String, int> retainedRequiredTokens = <String, int>{};

    void retainToken(String token) {
      filtered.add(token);
      retainedRequiredTokens.update(
        token,
        (int count) => count + 1,
        ifAbsent: () => 1,
      );
    }

    for (int index = 0; index < recognized.length;) {
      List<String>? matchedForm;
      for (final List<String> form in forms) {
        if (_matchesAt(recognized, index, form)) {
          matchedForm = form;
          break;
        }
      }
      if (matchedForm == null) {
        retainToken(recognized[index]);
        index++;
      } else {
        final bool neededForRequiredWord = matchedForm.any(
          (String token) =>
              (retainedRequiredTokens[token] ?? 0) <
              (requiredTokenBudget[token] ?? 0),
        );
        if (neededForRequiredWord) {
          for (final String token in matchedForm) {
            retainToken(token);
          }
        }
        index += matchedForm.length;
      }
    }
    return filtered;
  }

  static List<String> _normalize(String text) {
    final String normalizedApostrophes = text.toLowerCase().replaceAll(
      RegExp('[\u2018\u2019\u02bc]'),
      "'",
    );
    final List<String> tokens = _splitWords(normalizedApostrophes);
    final List<String> normalizedTokens = <String>[];
    for (final String token in tokens) {
      final List<String>? expansion = _contractions[token];
      if (expansion == null) {
        normalizedTokens.add(token);
      } else {
        normalizedTokens.addAll(expansion);
      }
    }
    return normalizedTokens;
  }

  static List<String> _splitWords(String text) => text
      .toLowerCase()
      .replaceAll(RegExp('[\u2018\u2019\u02bc]'), "'")
      .replaceAll(RegExp(r"[^a-z0-9']+"), ' ')
      .trim()
      .split(RegExp(r'\s+'))
      .where((String token) => token.isNotEmpty)
      .toList();
}

enum PhraseWordStatus { correct, incorrect, optional, unassessed }

class PhraseWordEvaluation {
  const PhraseWordEvaluation({required this.word, required this.status});

  final String word;
  final PhraseWordStatus status;
}

class PhraseAttemptResult {
  const PhraseAttemptResult({
    required this.hasTranscript,
    required this.words,
    required this.additionalWords,
    this.isCorrect = false,
    this.accuracy = 0,
  });

  final bool hasTranscript;
  final List<PhraseWordEvaluation> words;
  final List<String> additionalWords;
  final bool isCorrect;
  final double accuracy;
}

enum _AlignmentOperation { match, missing, substitute, additional }

class _ExpectedWord {
  const _ExpectedWord({required this.wordIndex, required this.alternatives});

  final int wordIndex;
  final List<List<String>> alternatives;
}
