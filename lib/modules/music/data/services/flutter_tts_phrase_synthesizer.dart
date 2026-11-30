import 'dart:io';

import 'package:flutter_tts/flutter_tts.dart';

import '../../domain/services/phrase_tts_service.dart';

class FlutterTtsPhraseSynthesizer implements PhraseTtsService {
  FlutterTtsPhraseSynthesizer({FlutterTts? tts}) : _tts = tts ?? FlutterTts();

  static const double _androidNormalSpeechRate = 0.5;
  static const double _iosNormalSpeechRate = 0.5;

  final FlutterTts _tts;
  int _requestId = 0;
  bool _isDisposed = false;

  @override
  Future<void> speakPhrase(
    String text, {
    required String language,
    required double speed,
  }) async {
    if (_isDisposed) {
      return;
    }

    final int requestId = ++_requestId;
    try {
      await _tts.stop();
      if (requestId != _requestId) {
        return;
      }

      if (Platform.isIOS) {
        await _requireSuccess(
          _tts.setSharedInstance(true),
          'activate the iOS audio session',
        );
        await _requireSuccess(
          _tts.setIosAudioCategory(
            IosTextToSpeechAudioCategory.playback,
            const <IosTextToSpeechAudioCategoryOptions>[
              IosTextToSpeechAudioCategoryOptions.mixWithOthers,
            ],
            IosTextToSpeechAudioMode.spokenAudio,
          ),
          'configure the iOS audio session',
        );
      }
      if (requestId != _requestId) {
        return;
      }

      final Object? languageAvailable = await _tts.isLanguageAvailable(
        language,
      );
      if (languageAvailable != true) {
        throw Exception('No text-to-speech voice is available for $language.');
      }
      if (requestId != _requestId) {
        return;
      }

      await _requireSuccess(_tts.setLanguage(language), 'set the language');
      if (requestId != _requestId) {
        return;
      }

      await _requireSuccess(
        _tts.setSpeechRate(_speechRate(speed)),
        'set the speech rate',
      );
      if (requestId != _requestId) {
        return;
      }

      await _requireSuccess(_tts.speak(text), 'start speech');
    } on Exception {
      if (!_isDisposed && requestId == _requestId) {
        rethrow;
      }
    }
  }

  double _speechRate(double speed) => Platform.isIOS
      ? _iosNormalSpeechRate * speed
      : _androidNormalSpeechRate * speed;

  Future<void> _requireSuccess(
    Future<dynamic> operation,
    String description,
  ) async {
    final Object? result = await operation;
    if (result != 1) {
      throw Exception('Could not $description (result: $result).');
    }
  }

  @override
  Future<void> stop() async {
    if (_isDisposed) {
      return;
    }
    _requestId++;
    try {
      await _tts.stop();
    } on Exception {
      if (!_isDisposed) {
        rethrow;
      }
    }
  }

  @override
  Future<void> dispose() async {
    _isDisposed = true;
    _requestId++;
  }
}
