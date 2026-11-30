import 'package:just_audio/just_audio.dart';

import '../../domain/services/phrase_audio_service.dart';

class JustAudioPhrasePlayer implements PhraseAudioService {
  JustAudioPhrasePlayer({AudioPlayer? player})
    : _player = player ?? AudioPlayer();

  final AudioPlayer _player;
  int _requestId = 0;

  @override
  Future<void> playAsset(String assetPath, {required double speed}) async {
    final int requestId = ++_requestId;
    await _player.stop();
    if (requestId != _requestId) {
      return;
    }

    await _player.setAsset(assetPath);
    if (requestId != _requestId) {
      return;
    }

    await _player.setSpeed(speed);
    if (requestId != _requestId) {
      return;
    }

    await _player.play();
  }

  @override
  Future<void> setSpeed(double speed) => _player.setSpeed(speed);

  @override
  Future<void> stop() async {
    _requestId++;
    await _player.stop();
  }

  @override
  Future<void> dispose() async {
    _requestId++;
    await _player.dispose();
  }
}
