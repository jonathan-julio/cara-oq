class Phrase {
  const Phrase({
    required this.id,
    required this.order,
    required this.original,
    required this.translation,
    required this.words,
    required this.audioAssetPath,
    this.referenceDuration = Duration.zero,
  });

  final String id;
  final int order;
  final String original;
  final String translation;
  final List<PhraseWord> words;
  final String audioAssetPath;
  final Duration referenceDuration;
}

class PhraseWord {
  const PhraseWord({
    required this.original,
    required this.translation,
    String? standardForm,
    this.acceptedForms = const <String>[],
    this.requiredForRecognition = true,
  }) : standardForm = standardForm ?? original;

  final String original;
  final String standardForm;
  final List<String> acceptedForms;
  final bool requiredForRecognition;
  final String translation;
}
