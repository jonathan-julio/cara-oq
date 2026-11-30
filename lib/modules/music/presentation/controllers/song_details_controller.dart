import 'dart:async';

import 'package:get/get.dart';

import '../../domain/entities/learning_progress.dart';
import '../../domain/entities/phrase.dart';
import '../../domain/entities/song.dart';
import '../../domain/repositories/learning_progress_repository.dart';
import '../../domain/repositories/song_repository.dart';

class SongDetailsController extends GetxController {
  SongDetailsController({
    required this.song,
    required SongRepository songRepository,
    required LearningProgressRepository learningProgressRepository,
  }) : _songRepository = songRepository,
       _learningProgressRepository = learningProgressRepository;

  final Song song;
  final SongRepository _songRepository;
  final LearningProgressRepository _learningProgressRepository;
  final RxList<Phrase> phrases = <Phrase>[].obs;
  final Rx<LearningProgress> progress = const LearningProgress(
    totalPhraseCount: 0,
    learnedPhraseCount: 0,
  ).obs;
  final RxBool isLoading = true.obs;
  final RxnString errorMessage = RxnString();
  final RxnString progressErrorMessage = RxnString();
  StreamSubscription<String>? _progressSubscription;

  bool get canStartLearning =>
      !isLoading.value && errorMessage.value == null && phrases.isNotEmpty;

  @override
  void onInit() {
    super.onInit();
    _progressSubscription = _learningProgressRepository.songProgressChanges
        .where((String songId) => songId == song.id)
        .listen((String _) => unawaited(_loadProgress()));
    unawaited(loadPhrases());
  }

  @override
  void onClose() {
    unawaited(_progressSubscription?.cancel());
    super.onClose();
  }

  Future<void> loadPhrases() async {
    isLoading.value = true;
    errorMessage.value = null;
    progressErrorMessage.value = null;
    try {
      final List<Phrase> loadedPhrases = await _songRepository.getPhrases(song);
      phrases.assignAll(loadedPhrases);
      await _loadProgress();
    } on Exception catch (error) {
      errorMessage.value = 'Não foi possível carregar as frases: $error';
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _loadProgress() async {
    progressErrorMessage.value = null;
    try {
      final Set<String> storedLearnedPhraseIds =
          await _learningProgressRepository.getLearnedPhraseIds(song.id);
      final Set<String> phraseIds = phrases
          .map((Phrase phrase) => phrase.id)
          .toSet();
      if (!isClosed) {
        progress.value = LearningProgress(
          totalPhraseCount: phrases.length,
          learnedPhraseCount: storedLearnedPhraseIds
              .intersection(phraseIds)
              .length,
        );
      }
    } on Exception catch (error) {
      if (!isClosed) {
        progressErrorMessage.value =
            'Não foi possível carregar o progresso salvo: $error';
      }
    }
  }
}
