import 'package:cara_oq/core/theme/app_theme.dart';
import 'package:cara_oq/modules/music/domain/entities/phrase.dart';
import 'package:cara_oq/modules/music/domain/entities/song.dart';
import 'package:cara_oq/modules/music/domain/repositories/learning_progress_repository.dart';
import 'package:cara_oq/modules/music/domain/repositories/song_repository.dart';
import 'package:cara_oq/modules/music/presentation/controllers/library_controller.dart';
import 'package:cara_oq/modules/music/presentation/pages/music_library_page.dart';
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
  const Phrase phrase = Phrase(
    id: 'phrase-1',
    order: 1,
    original: 'A phrase',
    translation: '',
    words: <PhraseWord>[],
    audioAssetPath: '',
  );

  testWidgets('shows per-song learning progress in the library', (
    WidgetTester tester,
  ) async {
    Get.put<LibraryController>(
      LibraryController(
        songRepository: const _FakeSongRepository(song, phrase),
        learningProgressRepository: const _FakeLearningProgressRepository(),
      ),
    );

    await tester.pumpWidget(
      GetMaterialApp(theme: AppTheme.dark, home: const MusicLibraryPage()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Etapa inicial · 50%'), findsOneWidget);
    Get.reset();
  });
}

class _FakeSongRepository implements SongRepository {
  const _FakeSongRepository(this.song, this.phrase);

  final Song song;
  final Phrase phrase;

  @override
  Future<List<Phrase>> getPhrases(Song song) async => <Phrase>[phrase];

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
