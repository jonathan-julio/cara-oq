import 'dart:async';

import 'package:get/get.dart';

import '../../../../modules/music/domain/entities/learning_progress.dart';
import '../../../../modules/music/domain/entities/phrase.dart';
import '../../../../modules/music/domain/entities/song.dart';
import '../../../../modules/music/domain/repositories/learning_progress_repository.dart';
import '../../../../modules/music/domain/repositories/song_repository.dart';

class HomeProgressController extends GetxController {
  HomeProgressController({
    required SongRepository songRepository,
    required LearningProgressRepository learningProgressRepository,
  }) : _songRepository = songRepository,
       _learningProgressRepository = learningProgressRepository;

  final SongRepository _songRepository;
  final LearningProgressRepository _learningProgressRepository;
  final RxBool isLoading = true.obs;
  final RxnString errorMessage = RxnString();
  final RxList<Song> songsInProgress = <Song>[].obs;
  final RxMap<String, LearningProgress> progressBySong =
      <String, LearningProgress>{}.obs;
  StreamSubscription<String>? _progressSubscription;

  @override
  void onInit() {
    super.onInit();
    _progressSubscription = _learningProgressRepository.songProgressChanges
        .listen((String _) => unawaited(loadProgress()));
    unawaited(loadProgress());
  }

  @override
  void onClose() {
    unawaited(_progressSubscription?.cancel());
    super.onClose();
  }

  Future<void> loadProgress() async {
    isLoading.value = true;
    errorMessage.value = null;
    try {
      final List<Song> songs = await _songRepository.getSongs();
      final Map<String, Set<String>> allLearnedPhraseIds =
          await _learningProgressRepository.getAllLearnedPhraseIds();
      final List<Song> loadedSongsInProgress = <Song>[];
      final Map<String, LearningProgress> loadedProgressBySong =
          <String, LearningProgress>{};
      for (final Song song in songs) {
        final List<Phrase> phrases = await _songRepository.getPhrases(song);
        final Set<String> phraseIds = phrases
            .map((Phrase phrase) => phrase.id)
            .toSet();
        final LearningProgress songProgress = LearningProgress(
          totalPhraseCount: phrases.length,
          learnedPhraseCount:
              (allLearnedPhraseIds[song.id] ?? const <String>{})
                  .intersection(phraseIds)
                  .length,
        );
        if (songProgress.learnedPhraseCount > 0) {
          loadedSongsInProgress.add(song);
          loadedProgressBySong[song.id] = songProgress;
        }
      }
      songsInProgress.assignAll(loadedSongsInProgress);
      progressBySong.assignAll(loadedProgressBySong);
    } on Exception catch (error) {
      errorMessage.value = 'Não foi possível carregar o progresso: $error';
    } finally {
      isLoading.value = false;
    }
  }
}
