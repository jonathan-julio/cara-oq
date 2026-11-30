import 'package:cara_oq/core/theme/app_theme.dart';
import 'package:cara_oq/modules/home/presentation/controllers/home_progress_controller.dart';
import 'package:cara_oq/modules/home/presentation/widgets/learning_progress_card.dart';
import 'package:cara_oq/modules/music/domain/entities/phrase.dart';
import 'package:cara_oq/modules/music/domain/entities/song.dart';
import 'package:cara_oq/modules/music/domain/repositories/learning_progress_repository.dart';
import 'package:cara_oq/modules/music/domain/repositories/song_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

void main() {
  const Song song = Song(
    id: 'song-id',
    title: 'Song title',
    artist: 'Artist name',
    coverAssetPath: '',
    audioAssetPath: '',
    metadataAssetPath: '',
  );
  const List<Phrase> phrases = <Phrase>[
    Phrase(
      id: 'phrase-1',
      order: 1,
      original: 'One',
      translation: '',
      words: <PhraseWord>[],
      audioAssetPath: '',
    ),
    Phrase(
      id: 'phrase-2',
      order: 2,
      original: 'Two',
      translation: '',
      words: <PhraseWord>[],
      audioAssetPath: '',
    ),
  ];

  testWidgets('shows aggregate learning progress on the home card', (
    WidgetTester tester,
  ) async {
    Get.put<HomeProgressController>(
      HomeProgressController(
        songRepository: const _FakeSongRepository(song, phrases),
        learningProgressRepository: const _FakeLearningProgressRepository(),
      ),
    );

    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.dark,
        home: const Scaffold(body: LearningProgressCard()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Etapa inicial · 25%'), findsOneWidget);
    expect(find.text('1 de 2 frases aprovadas'), findsOneWidget);
    Get.reset();
  });
}

class _FakeSongRepository implements SongRepository {
  const _FakeSongRepository(this.song, this.phrases);

  final Song song;
  final List<Phrase> phrases;

  @override
  Future<List<Phrase>> getPhrases(Song song) async => phrases;

  @override
  Future<List<Song>> getSongs() async => <Song>[song];
}

class _FakeLearningProgressRepository implements LearningProgressRepository {
  const _FakeLearningProgressRepository();

  @override
  Stream<String> get songProgressChanges => const Stream<String>.empty();

  @override
  Future<Set<String>> getLearnedPhraseIds(String songId) async =>
      const <String>{'phrase-1'};

  @override
  Future<Map<String, Set<String>>> getAllLearnedPhraseIds() async =>
      const <String, Set<String>>{
        'song-id': <String>{'phrase-1'},
      };

  @override
  Future<void> markPhraseLearned(String songId, String phraseId) async {}
}
