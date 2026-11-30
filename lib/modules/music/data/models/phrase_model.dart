import '../../domain/entities/phrase.dart';

class PhraseModel {
  const PhraseModel({
    required this.id,
    required this.order,
    required this.original,
    required this.translation,
    required this.words,
    required this.audioAssetPath,
    required this.referenceDuration,
  });

  final String id;
  final int order;
  final String original;
  final String translation;
  final List<PhraseWordModel> words;
  final String audioAssetPath;
  final Duration referenceDuration;

  factory PhraseModel.fromJson(Map<String, Object?> json) {
    final Object? orderValue = json['order'];
    if (orderValue is! int || orderValue < 1) {
      throw const FormatException(
        'O campo "order" deve ser um inteiro positivo.',
      );
    }

    final Object? wordsValue = json['words'];
    if (wordsValue != null && wordsValue is! List<Object?>) {
      throw const FormatException(
        'O campo "words" precisa ser uma lista de palavras.',
      );
    }

    final String audioAssetPath = _requiredString(
      json,
      'audio',
      alias: 'audioPath',
    );
    _validateAudioAssetPath(audioAssetPath);
    final Object? startValue = json['startSeconds'];
    final Object? endValue = json['endSeconds'];
    final Duration referenceDuration = _referenceDuration(startValue, endValue);

    return PhraseModel(
      id: _requiredString(json, 'id'),
      order: orderValue,
      original: _contentString(json, 'original', alias: 'text'),
      translation: _contentString(json, 'translation'),
      words: (wordsValue as List<Object?>? ?? const <Object?>[])
          .map((Object? value) {
            if (value is! Map<String, Object?>) {
              throw const FormatException(
                'Cada item de "words" precisa ser um objeto JSON.',
              );
            }
            return PhraseWordModel.fromJson(value);
          })
          .toList(growable: false),
      audioAssetPath: audioAssetPath,
      referenceDuration: referenceDuration,
    );
  }

  static Duration _referenceDuration(Object? startValue, Object? endValue) {
    if (startValue is! num ||
        endValue is! num ||
        !startValue.isFinite ||
        !endValue.isFinite ||
        startValue < 0 ||
        endValue <= startValue) {
      return Duration.zero;
    }
    return Duration(milliseconds: ((endValue - startValue) * 1000).round());
  }

  Phrase toEntity() {
    return Phrase(
      id: id,
      order: order,
      original: original,
      translation: translation,
      words: words
          .map((PhraseWordModel word) => word.toEntity())
          .toList(growable: false),
      audioAssetPath: audioAssetPath,
      referenceDuration: referenceDuration,
    );
  }

  static String _requiredString(
    Map<String, Object?> json,
    String key, {
    String? alias,
  }) {
    final Object? value = json[key] ?? (alias == null ? null : json[alias]);
    if (value is! String || value.trim().isEmpty) {
      throw FormatException('O campo "$key" deve ser um texto não vazio.');
    }
    return value;
  }

  static String _contentString(
    Map<String, Object?> json,
    String key, {
    String? alias,
  }) {
    final Object? value = json[key] ?? (alias == null ? null : json[alias]);
    if (value == null) {
      return '';
    }
    if (value is! String) {
      throw FormatException('O campo "$key" precisa ser um texto.');
    }
    return value;
  }

  static void _validateAudioAssetPath(String path) {
    final List<String> segments = path.split('/');
    if (!path.startsWith('assets/songs/') ||
        path.contains(r'\') ||
        segments.any(
          (String segment) =>
              segment.isEmpty || segment == '.' || segment == '..',
        )) {
      throw const FormatException(
        'O campo "audio" precisa ser um caminho válido dentro de assets/songs/.',
      );
    }
  }
}

class PhraseWordModel {
  const PhraseWordModel({
    required this.original,
    required this.standardForm,
    required this.acceptedForms,
    required this.requiredForRecognition,
    required this.translation,
  });

  final String original;
  final String standardForm;
  final List<String> acceptedForms;
  final bool requiredForRecognition;
  final String translation;

  factory PhraseWordModel.fromJson(Map<String, Object?> json) {
    final String original = PhraseModel._contentString(
      json,
      'original',
      alias: 'text',
    );
    final Object? acceptedFormsValue = json['acceptedForms'];
    if (acceptedFormsValue != null &&
        (acceptedFormsValue is! List<Object?> ||
            acceptedFormsValue.any((Object? value) => value is! String))) {
      throw const FormatException(
        'O campo "acceptedForms" precisa ser uma lista de textos.',
      );
    }

    final Object? requiredForRecognitionValue = json['requiredForRecognition'];
    if (requiredForRecognitionValue != null &&
        requiredForRecognitionValue is! bool) {
      throw const FormatException(
        'O campo "requiredForRecognition" precisa ser booleano.',
      );
    }

    return PhraseWordModel(
      original: original,
      standardForm: PhraseModel._contentString(json, 'standardForm').isEmpty
          ? original
          : PhraseModel._contentString(json, 'standardForm'),
      acceptedForms: (acceptedFormsValue as List<Object?>? ?? const <Object?>[])
          .cast<String>()
          .toList(growable: false),
      requiredForRecognition: requiredForRecognitionValue as bool? ?? true,
      translation: PhraseModel._contentString(json, 'translation'),
    );
  }

  PhraseWord toEntity() {
    return PhraseWord(
      original: original,
      standardForm: standardForm,
      acceptedForms: acceptedForms,
      requiredForRecognition: requiredForRecognition,
      translation: translation,
    );
  }
}
