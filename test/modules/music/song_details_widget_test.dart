import 'package:cara_oq/core/theme/app_theme.dart';
import 'package:cara_oq/modules/music/domain/entities/song.dart';
import 'package:cara_oq/modules/music/domain/entities/phrase.dart';
import 'package:cara_oq/modules/music/domain/repositories/learning_progress_repository.dart';
import 'package:cara_oq/modules/music/domain/repositories/song_repository.dart';
import 'package:cara_oq/modules/music/presentation/controllers/song_details_controller.dart';
import 'package:cara_oq/modules/music/presentation/pages/song_details_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

void main() {
  const Song song = Song(
    id: 'test-song',
    title: 'Song title',
    artist: 'Artist name',
    coverAssetPath: '',
    audioAssetPath: 'assets/songs/test-song/audio.mp3',
    metadataAssetPath: 'assets/songs/test-song/song.json',
  );

  testWidgets('keeps learning disabled when the song has no phrases', (
    WidgetTester tester,
  ) async {
    Get.put<SongDetailsController>(
      SongDetailsController(
        song: song,
        songRepository: _FakeSongRepository(const <Phrase>[]),
        learningProgressRepository: _FakeLearningProgressRepository(),
      ),
    );

    await tester.pumpWidget(
      GetMaterialApp(theme: AppTheme.dark, home: const SongDetailsPage()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Song title'), findsOneWidget);
    expect(find.text('Artist name'), findsOneWidget);
    expect(find.text('Não iniciada'), findsOneWidget);
    expect(find.text('Sem progresso'), findsOneWidget);
    expect(
      find.text('Esta música ainda não tem frases disponíveis.'),
      findsOneWidget,
    );

    final FilledButton button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Iniciar aprendizado'),
    );
    expect(button.onPressed, isNull);
    Get.reset();
  });

  testWidgets('enables learning when phrases are available', (
    WidgetTester tester,
  ) async {
    Get.put<SongDetailsController>(
      SongDetailsController(
        song: song,
        songRepository: _FakeSongRepository(<Phrase>[_phrase]),
        learningProgressRepository: _FakeLearningProgressRepository(),
      ),
    );

    await tester.pumpWidget(
      GetMaterialApp(theme: AppTheme.dark, home: const SongDetailsPage()),
    );
    await tester.pumpAndSettle();

    expect(find.text('1 frase disponível'), findsOneWidget);

    final FilledButton button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Iniciar aprendizado'),
    );
    expect(button.onPressed, isNotNull);
    Get.reset();
  });

  testWidgets(
    'shows completion at fifty percent and keeps final challenge locked',
    (WidgetTester tester) async {
      Get.put<SongDetailsController>(
        SongDetailsController(
          song: song,
          songRepository: _FakeSongRepository(<Phrase>[_phrase]),
          learningProgressRepository: _FakeLearningProgressRepository(
            learnedPhraseIds: const <String>{'phrase-1'},
          ),
        ),
      );

      await tester.pumpWidget(
        GetMaterialApp(theme: AppTheme.dark, home: const SongDetailsPage()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Primeira etapa concluída'), findsOneWidget);
      expect(find.text('50%'), findsOneWidget);
      final OutlinedButton finalChallenge = tester.widget<OutlinedButton>(
        find.widgetWithText(OutlinedButton, 'Desafio final · 50% a 100%'),
      );
      expect(finalChallenge.onPressed, isNull);
      Get.reset();
    },
  );
}

const Phrase _phrase = Phrase(
  id: 'phrase-1',
  order: 1,
  original: 'You are here',
  translation: 'Você está aqui',
  words: <PhraseWord>[
    PhraseWord(original: 'You', translation: 'Você'),
    PhraseWord(original: 'are', translation: 'está'),
    PhraseWord(original: 'here', translation: 'aqui'),
  ],
  audioAssetPath: 'assets/songs/test-song/phrases/001.mp3',
);

class _FakeSongRepository implements SongRepository {
  const _FakeSongRepository(this.phrases);

  final List<Phrase> phrases;

  @override
  Future<List<Phrase>> getPhrases(Song song) async => phrases;

  @override
  Future<List<Song>> getSongs() async => const <Song>[];
}

class _FakeLearningProgressRepository implements LearningProgressRepository {
  const _FakeLearningProgressRepository({
    this.learnedPhraseIds = const <String>{},
  });

  final Set<String> learnedPhraseIds;

  @override
  Stream<String> get songProgressChanges => const Stream<String>.empty();

  @override
  Future<Set<String>> getLearnedPhraseIds(String songId) async =>
      learnedPhraseIds;

  @override
  Future<Map<String, Set<String>>> getAllLearnedPhraseIds() async =>
      const <String, Set<String>>{};

  @override
  Future<void> markPhraseLearned(String songId, String phraseId) async {}
}
