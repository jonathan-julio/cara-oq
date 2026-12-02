import 'package:get/get.dart';

import '../../modules/music/data/repositories/asset_song_repository.dart';
import '../../modules/music/data/repositories/shared_preferences_learning_progress_repository.dart';
import '../../modules/music/data/services/flutter_tts_phrase_synthesizer.dart';
import '../../modules/music/data/services/phrase_audio_player.dart';
import '../../modules/music/data/services/whisper_voice_practice_service.dart';
import '../../modules/music/domain/repositories/learning_progress_repository.dart';
import '../../modules/music/domain/repositories/song_repository.dart';
import '../../modules/music/domain/services/phrase_attempt_evaluator.dart';
import '../../modules/music/domain/services/phrase_audio_service.dart';
import '../../modules/music/domain/services/phrase_tts_service.dart';
import '../../modules/music/domain/services/voice_practice_service.dart';

abstract final class AppDependencies {
  static void registerRepositories() {
    _registerIfMissing<SongRepository>(AssetSongRepository.new, fenix: true);
    _registerIfMissing<LearningProgressRepository>(
      SharedPreferencesLearningProgressRepository.new,
      fenix: true,
    );
  }

  static void registerLearningServices() {
    _registerIfMissing<PhraseAudioService>(JustAudioPhrasePlayer.new);
    _registerIfMissing<PhraseTtsService>(FlutterTtsPhraseSynthesizer.new);
    _registerIfMissing<VoicePracticeService>(WhisperVoicePracticeService.new);
    _registerIfMissing<PhraseAttemptEvaluator>(
      WordAlignmentPhraseAttemptEvaluator.new,
    );
  }

  static void _registerIfMissing<T>(
    InstanceBuilderCallback<T> builder, {
    bool fenix = false,
  }) {
    if (!Get.isRegistered<T>()) {
      Get.lazyPut<T>(builder, fenix: fenix);
    }
  }
}
