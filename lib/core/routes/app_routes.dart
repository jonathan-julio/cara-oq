import 'dart:async';

import 'package:get/get.dart';

import '../di/app_dependencies.dart';
import '../../modules/home/presentation/pages/home_page.dart';
import '../../modules/music/domain/entities/song.dart';
import '../../modules/music/domain/repositories/learning_progress_repository.dart';
import '../../modules/music/domain/repositories/song_repository.dart';
import '../../modules/music/domain/services/phrase_audio_service.dart';
import '../../modules/music/domain/services/phrase_attempt_evaluator.dart';
import '../../modules/music/domain/services/phrase_tts_service.dart';
import '../../modules/music/domain/services/voice_practice_service.dart';
import '../../modules/home/presentation/controllers/home_progress_controller.dart';
import '../../modules/music/presentation/controllers/learning_controller.dart';
import '../../modules/music/presentation/controllers/library_controller.dart';
import '../../modules/music/presentation/controllers/song_details_controller.dart';
import '../../modules/music/presentation/pages/learning_page.dart';
import '../../modules/music/presentation/pages/music_library_page.dart';
import '../../modules/music/presentation/pages/song_details_page.dart';
import '../../modules/profile/presentation/controllers/profile_controller.dart';
import '../../modules/profile/presentation/pages/profile_page.dart';
import 'app_route_names.dart';

abstract final class AppRoutes {
  static const String home = AppRouteNames.home;
  static const String musicLibrary = AppRouteNames.musicLibrary;
  static const String songDetails = AppRouteNames.songDetails;
  static const String learning = AppRouteNames.learning;
  static const String profile = AppRouteNames.profile;

  static final List<GetPage<dynamic>> pages = <GetPage<dynamic>>[
    GetPage<dynamic>(
      name: home,
      page: () => const HomePage(),
      binding: BindingsBuilder(() {
        AppDependencies.registerRepositories();
        Get.lazyPut<HomeProgressController>(
          () => HomeProgressController(
            songRepository: Get.find<SongRepository>(),
            learningProgressRepository: Get.find<LearningProgressRepository>(),
          ),
        );
      }),
    ),
    GetPage<dynamic>(
      name: musicLibrary,
      page: () => const MusicLibraryPage(),
      binding: BindingsBuilder(() {
        AppDependencies.registerRepositories();
        Get.lazyPut<LibraryController>(
          () => LibraryController(
            songRepository: Get.find<SongRepository>(),
            learningProgressRepository: Get.find<LearningProgressRepository>(),
          ),
        );
      }),
    ),
    GetPage<dynamic>(
      name: songDetails,
      page: () => const SongDetailsPage(),
      binding: BindingsBuilder(() {
        AppDependencies.registerRepositories();
        Get.lazyPut<SongDetailsController>(
          () => SongDetailsController(
            song: _requiredSongArgument(),
            songRepository: Get.find<SongRepository>(),
            learningProgressRepository: Get.find<LearningProgressRepository>(),
          ),
        );
      }),
    ),
    GetPage<dynamic>(
      name: learning,
      page: () {
        final LearningController controller = Get.find<LearningController>();
        if (!controller.isLoading.value && !controller.isVoicePracticeBusy) {
          unawaited(controller.loadPhrases());
        }
        return const LearningPage();
      },
      binding: BindingsBuilder(() {
        AppDependencies.registerRepositories();
        AppDependencies.registerLearningServices();
        Get.lazyPut<LearningController>(
          () => LearningController(
            song: _requiredSongArgument(),
            songRepository: Get.find<SongRepository>(),
            learningProgressRepository: Get.find<LearningProgressRepository>(),
            audioPlayer: Get.find<PhraseAudioService>(),
            phraseAttemptEvaluator: Get.find<PhraseAttemptEvaluator>(),
            voicePracticeService: Get.find<VoicePracticeService>(),
            ttsService: Get.find<PhraseTtsService>(),
            currentDifficulty: () =>
                Get.find<ProfileController>().difficulty.value,
          ),
        );
      }),
    ),
    GetPage<dynamic>(name: profile, page: () => const ProfilePage()),
  ];

  static Song _requiredSongArgument() {
    final Object? argument = Get.arguments;
    if (argument is! Song) {
      throw ArgumentError.value(
        argument,
        'Get.arguments',
        'A música selecionada é obrigatória.',
      );
    }
    return argument;
  }
}
