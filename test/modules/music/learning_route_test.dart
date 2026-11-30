import 'dart:async';

import 'package:cara_oq/core/routes/app_route_names.dart';
import 'package:cara_oq/core/routes/app_routes.dart';
import 'package:cara_oq/core/theme/app_theme.dart';
import 'package:cara_oq/modules/music/domain/entities/phrase.dart';
import 'package:cara_oq/modules/music/domain/entities/song.dart';
import 'package:cara_oq/modules/music/domain/repositories/song_repository.dart';
import 'package:cara_oq/modules/music/domain/services/phrase_audio_service.dart';
import 'package:cara_oq/modules/music/domain/services/phrase_attempt_evaluator.dart';
import 'package:cara_oq/modules/music/domain/services/voice_practice_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues(<String, Object>{});

  const Song song = Song(
    id: 'song-id',
    title: 'Song title',
    artist: 'Artist name',
    coverAssetPath: '',
    audioAssetPath: 'assets/songs/song-id/audio.mp3',
    metadataAssetPath: 'assets/songs/song-id/song.json',
  );
  const Phrase firstPhrase = Phrase(
    id: 'phrase-1',
    order: 1,
    original: 'First phrase',
    translation: 'Primeira frase',
    words: <PhraseWord>[
      PhraseWord(original: 'First', translation: 'Primeira'),
      PhraseWord(original: 'phrase', translation: 'frase'),
    ],
    audioAssetPath: 'assets/songs/song-id/phrases/001.mp3',
  );
  const Phrase secondPhrase = Phrase(
    id: 'phrase-2',
    order: 2,
    original: 'Second phrase',
    translation: 'Segunda frase',
    words: <PhraseWord>[
      PhraseWord(original: 'Second', translation: 'Segunda'),
      PhraseWord(original: 'phrase', translation: 'frase'),
    ],
    audioAssetPath: 'assets/songs/song-id/phrases/002.mp3',
  );

  testWidgets('starts learning from the selected song details', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.dark,
        initialRoute: AppRouteNames.home,
        initialBinding: BindingsBuilder(() {
          Get.put<SongRepository>(
            _FakeSongRepository(<Phrase>[firstPhrase, secondPhrase]),
          );
          Get.put<PhraseAudioService>(_FakeAudioService());
          Get.put<PhraseAttemptEvaluator>(
            const WordAlignmentPhraseAttemptEvaluator(),
          );
          Get.put<VoicePracticeService>(_FakeVoicePracticeService());
        }),
        getPages: AppRoutes.pages,
      ),
    );

    unawaited(Get.toNamed<void>(AppRouteNames.songDetails, arguments: song));
    await tester.pumpAndSettle();

    expect(find.text('2 frases disponíveis'), findsOneWidget);
    await tester.tap(find.text('Iniciar aprendizado'));
    await tester.pumpAndSettle();

    expect(find.text('1 / 2'), findsOneWidget);
    expect(find.text('First'), findsOneWidget);
    expect(find.text('Primeira frase'), findsOneWidget);
    Get.reset();
  });
}

class _FakeSongRepository implements SongRepository {
  const _FakeSongRepository(this.phrases);

  final List<Phrase> phrases;

  @override
  Future<List<Phrase>> getPhrases(Song song) async => phrases;

  @override
  Future<List<Song>> getSongs() async => const <Song>[];
}

class _FakeAudioService implements PhraseAudioService {
  @override
  Future<void> playAsset(String assetPath, {required double speed}) async {}

  @override
  Future<void> setSpeed(double speed) async {}

  @override
  Future<void> stop() async {}

  @override
  Future<void> dispose() async {}
}

class _FakeVoicePracticeService implements VoicePracticeService {
  @override
  Future<void> startRecording({
    required Duration referenceDuration,
    required void Function() onInterrupted,
    required void Function() onAutoStop,
  }) async {}

  @override
  Future<String> stopAndTranscribe() async => '';

  @override
  Future<void> cancelRecording() async {}

  @override
  Future<void> dispose() async {}
}
