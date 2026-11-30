import '../entities/song.dart';
import '../entities/phrase.dart';

abstract interface class SongRepository {
  Future<List<Song>> getSongs();

  Future<List<Phrase>> getPhrases(Song song);
}
