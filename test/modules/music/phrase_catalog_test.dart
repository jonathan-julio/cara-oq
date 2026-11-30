import 'dart:convert';

import 'package:cara_oq/modules/music/data/models/phrase_model.dart';
import 'package:cara_oq/modules/music/data/repositories/asset_song_repository.dart';
import 'package:cara_oq/modules/music/domain/entities/phrase.dart';
import 'package:cara_oq/modules/music/domain/entities/song.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const Song song = Song(
    id: 'song-id',
    title: 'Song title',
    artist: 'Artist name',
    coverAssetPath: 'assets/songs/song-id/cover.png',
    audioAssetPath: 'assets/songs/song-id/audio.mp3',
    metadataAssetPath: 'assets/songs/song-id/song.json',
  );

  test('converts phrase and word fields into domain entities', () {
    final Phrase phrase = PhraseModel.fromJson(_phraseJson()).toEntity();

    expect(phrase.id, 'phrase-1');
    expect(phrase.order, 1);
    expect(phrase.original, 'You are here');
    expect(phrase.translation, 'Você está aqui');
    expect(phrase.audioAssetPath, 'assets/songs/song-id/phrases/001.mp3');
    expect(phrase.referenceDuration, const Duration(seconds: 3));
    expect(phrase.words, hasLength(3));
    expect(phrase.words.first.original, 'You');
    expect(phrase.words.first.translation, 'Você');
    expect(phrase.words.first.standardForm, 'You');
    expect(phrase.words.first.acceptedForms, isEmpty);
    expect(phrase.words.first.requiredForRecognition, isTrue);
  });

  test(
    'reads optional recognition forms and preserves defaults for old JSON',
    () {
      final Map<String, Object?> phraseJson = _phraseJson();
      final List<Object?> words = phraseJson['words']! as List<Object?>;
      final Map<String, Object?> firstWord =
          words.first! as Map<String, Object?>;
      firstWord.addAll(<String, Object?>{
        'standardForm': 'you',
        'acceptedForms': <String>['ya'],
        'requiredForRecognition': false,
      });

      final Phrase phrase = PhraseModel.fromJson(phraseJson).toEntity();
      final PhraseWord word = phrase.words.first;

      expect(word.original, 'You');
      expect(word.standardForm, 'you');
      expect(word.acceptedForms, <String>['ya']);
      expect(word.requiredForRecognition, isFalse);
      expect(phrase.words[1].standardForm, 'are');
      expect(phrase.words[1].acceptedForms, isEmpty);
      expect(phrase.words[1].requiredForRecognition, isTrue);
    },
  );

  test('accepts phrase field names produced by the preparation script', () {
    final Map<String, Object?> scriptEntry = _phraseJson();
    scriptEntry['text'] = scriptEntry.remove('original');
    scriptEntry['audioPath'] = scriptEntry.remove('audio');
    final List<Object?> words = scriptEntry['words']! as List<Object?>;
    for (final Object? value in words) {
      final Map<String, Object?> word = value! as Map<String, Object?>;
      word['text'] = word.remove('original');
    }

    final Phrase phrase = PhraseModel.fromJson(scriptEntry).toEntity();

    expect(phrase.original, 'You are here');
    expect(phrase.audioAssetPath, 'assets/songs/song-id/phrases/001.mp3');
    expect(phrase.words.first.original, 'You');
  });

  test('loads and sorts phrases by their declared order', () async {
    final AssetSongRepository repository = AssetSongRepository(
      bundle: _MemoryAssetBundle(<String, String>{
        song.metadataAssetPath: jsonEncode(<String, Object?>{
          'phrases': <Object?>[
            _phraseJson(id: 'phrase-2', order: 2),
            _phraseJson(id: 'phrase-1', order: 1),
          ],
        }),
      }),
    );

    final List<Phrase> phrases = await repository.getPhrases(song);

    expect(phrases.map((Phrase phrase) => phrase.order), <int>[1, 2]);
    expect(phrases.map((Phrase phrase) => phrase.id), <String>[
      'phrase-1',
      'phrase-2',
    ]);
  });

  test('returns an empty list for a song without phrases', () async {
    final AssetSongRepository repository = AssetSongRepository(
      bundle: _MemoryAssetBundle(<String, String>{
        song.metadataAssetPath: '{"phrases":[]}',
      }),
    );

    expect(await repository.getPhrases(song), isEmpty);
  });

  test('reports missing metadata as a format error', () async {
    final AssetSongRepository repository = AssetSongRepository(
      bundle: _MemoryAssetBundle(<String, String>{}),
    );

    await expectLater(repository.getPhrases(song), throwsFormatException);
  });

  test('keeps missing phrase translations explicitly empty', () async {
    final Map<String, Object?> missingTranslation = _phraseJson()
      ..remove('translation');
    final AssetSongRepository repository = AssetSongRepository(
      bundle: _MemoryAssetBundle(<String, String>{
        song.metadataAssetPath: jsonEncode(<String, Object?>{
          'phrases': <Object?>[missingTranslation],
        }),
      }),
    );

    final List<Phrase> phrases = await repository.getPhrases(song);

    expect(phrases.single.translation, isEmpty);
  });

  test('keeps missing word translations explicitly empty', () {
    final Map<String, Object?> phraseJson = _phraseJson();
    final List<Object?> words = phraseJson['words']! as List<Object?>;
    final Map<String, Object?> firstWord = words.first! as Map<String, Object?>;
    firstWord.remove('translation');

    final Phrase phrase = PhraseModel.fromJson(phraseJson).toEntity();

    expect(phrase.words.first.translation, isEmpty);
  });

  test('rejects invalid audio asset paths', () {
    expect(
      () => PhraseModel.fromJson(_phraseJson(audio: '../phrases/001.mp3')),
      throwsFormatException,
    );
  });

  test('rejects invalid reference audio boundaries', () {
    final Map<String, Object?> invalidDuration = _phraseJson()
      ..['endSeconds'] = 1.0;

    expect(() => PhraseModel.fromJson(invalidDuration), throwsFormatException);
  });

  test('loads packaged Babydoll assets and phrase clips', () async {
    final AssetSongRepository repository = AssetSongRepository();
    final List<Song> songs = await repository.getSongs();
    final Song babydoll = songs.single;
    final List<Phrase> phrases = await repository.getPhrases(babydoll);

    expect(phrases, hasLength(22));
    expect(
      phrases.first.audioAssetPath,
      'assets/songs/babydoll/phrases/001.mp3',
    );
    expect(
      phrases.last.audioAssetPath,
      'assets/songs/babydoll/phrases/022.mp3',
    );
    expect(phrases.every((Phrase phrase) => phrase.words.isNotEmpty), isTrue);

    await rootBundle.load(babydoll.coverAssetPath);
    await rootBundle.load(babydoll.audioAssetPath);
    for (final Phrase phrase in phrases) {
      await rootBundle.load(phrase.audioAssetPath);
    }
  });
}

Map<String, Object?> _phraseJson({
  String id = 'phrase-1',
  int order = 1,
  String audio = 'assets/songs/song-id/phrases/001.mp3',
}) {
  return <String, Object?>{
    'id': id,
    'order': order,
    'original': 'You are here',
    'translation': 'Você está aqui',
    'words': <Object?>[
      <String, Object?>{'original': 'You', 'translation': 'Você'},
      <String, Object?>{'original': 'are', 'translation': 'está'},
      <String, Object?>{'original': 'here', 'translation': 'aqui'},
    ],
    'audio': audio,
    'startSeconds': 1.0,
    'endSeconds': 4.0,
  };
}

class _MemoryAssetBundle extends CachingAssetBundle {
  _MemoryAssetBundle(this.assets);

  final Map<String, String> assets;

  @override
  Future<ByteData> load(String key) async {
    final String? content = assets[key];
    if (content == null) {
      throw FlutterError('Test asset not found: $key');
    }
    return ByteData.sublistView(Uint8List.fromList(utf8.encode(content)));
  }
}
