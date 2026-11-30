import 'dart:async';

import 'package:get/get.dart';

import '../../domain/entities/learning_progress.dart';
import '../../domain/entities/phrase.dart';
import '../../domain/entities/song.dart';
import '../../domain/repositories/learning_progress_repository.dart';
import '../../domain/repositories/song_repository.dart';

class LibraryController extends GetxController {
  LibraryController({
    required SongRepository songRepository,
    required LearningProgressRepository learningProgressRepository,
  }) : _songRepository = songRepository,
       _learningProgressRepository = learningProgressRepository;

  final SongRepository _songRepository;
  final LearningProgressRepository _learningProgressRepository;
  final RxList<Song> songs = <Song>[].obs;
  final RxMap<String, LearningProgress> progressBySong =
      <String, LearningProgress>{}.obs;
  final RxBool isLoading = true.obs;
  final RxnString errorMessage = RxnString();
  final RxnString progressErrorMessage = RxnString();
  StreamSubscription<String>? _progressSubscription;

  @override
  void onInit() {
    super.onInit();
    _progressSubscription = _learningProgressRepository.songProgressChanges
        .listen((String _) => unawaited(loadSongs()));
    unawaited(loadSongs());
  }

  @override
  void onClose() {
    unawaited(_progressSubscription?.cancel());
    super.onClose();
  }

  Future<void> loadSongs() async {
    isLoading.value = true;
    errorMessage.value = null;
    progressErrorMessage.value = null;
    try {
      final List<Song> loadedSongs = await _songRepository.getSongs();
      songs.assignAll(loadedSongs);
      progressBySong.clear();
      Map<String, Set<String>> allLearnedPhraseIds =
          const <String, Set<String>>{};
      try {
        allLearnedPhraseIds = await _learningProgressRepository
            .getAllLearnedPhraseIds();
      } on Exception catch (error) {
        progressErrorMessage.value =
            'Não foi possível carregar o progresso salvo: $error';
      }
      for (final Song song in loadedSongs) {
        try {
          final List<Phrase> phrases = await _songRepository.getPhrases(song);
          final Set<String> phraseIds = phrases
              .map((Phrase phrase) => phrase.id)
              .toSet();
          progressBySong[song.id] = LearningProgress(
            totalPhraseCount: phrases.length,
            learnedPhraseCount:
                (allLearnedPhraseIds[song.id] ?? const <String>{})
                    .intersection(phraseIds)
                    .length,
          );
        } on Exception catch (error) {
          progressErrorMessage.value =
              'Não foi possível carregar todo o progresso salvo: $error';
        }
      }
    } on Exception catch (error) {
      errorMessage.value = 'Não foi possível carregar o catálogo: $error';
    } finally {
      isLoading.value = false;
    }
  }
}
