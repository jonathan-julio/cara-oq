import 'package:cara_oq/modules/music/data/models/song_model.dart';
import 'package:cara_oq/modules/music/data/repositories/asset_song_repository.dart';
import 'package:cara_oq/modules/music/domain/entities/song.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SongModel', () {
    test('parses catalog fields and maps them into the domain entity', () {
      final SongModel model = SongModel.fromJson(<String, Object?>{
        'id': 'song-id',
        'title': 'Song title',
        'artist': 'Artist name',
        'cover': 'assets/songs/song-id/cover.png',
        'audio': 'assets/songs/song-id/audio.mp3',
        'metadata': 'assets/songs/song-id/song.json',
      });

      final Song entity = model.toEntity();

      expect(entity.id, 'song-id');
      expect(entity.title, 'Song title');
      expect(entity.artist, 'Artist name');
      expect(entity.coverAssetPath, 'assets/songs/song-id/cover.png');
      expect(entity.audioAssetPath, 'assets/songs/song-id/audio.mp3');
      expect(entity.metadataAssetPath, 'assets/songs/song-id/song.json');
    });

    test('rejects catalog entries missing required fields', () {
      expect(
        () => SongModel.fromJson(<String, Object?>{
          'id': 'song-id',
          'title': 'Song title',
          'artist': 'Artist name',
        }),
        throwsFormatException,
      );
    });
  });

  test('reads Babydoll from the asset catalog', () async {
    final List<Song> songs = await AssetSongRepository().getSongs();

    expect(songs, hasLength(1));
    expect(songs.single.id, 'babydoll');
    expect(songs.single.title, 'Babydoll');
    expect(songs.single.artist, 'Dominic Fike');
    expect(songs.single.coverAssetPath, 'assets/songs/babydoll/cover.png');
  });
}
