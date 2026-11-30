import 'package:cara_oq/modules/music/domain/entities/phrase.dart';
import 'package:cara_oq/modules/music/domain/entities/song.dart';
import 'package:cara_oq/modules/music/domain/repositories/learning_progress_repository.dart';
import 'package:cara_oq/modules/music/domain/repositories/song_repository.dart';
import 'package:cara_oq/modules/music/domain/services/phrase_audio_service.dart';
import 'package:cara_oq/modules/music/domain/services/phrase_attempt_evaluator.dart';
import 'package:cara_oq/modules/music/domain/services/phrase_tts_service.dart';
import 'package:cara_oq/modules/music/domain/services/voice_practice_service.dart';
import 'package:cara_oq/modules/music/presentation/controllers/learning_controller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('resumes at the first phrase that has not been approved', () async {
    final _MemoryLearningProgressRepository progressRepository =
        _MemoryLearningProgressRepository()
          ..learnedIds.addAll(<String>{'phrase-1', 'phrase-3'});
    final LearningController controller = _createController(
      progressRepository: progressRepository,
    );

    await controller.loadPhrases();

    expect(controller.currentPhrase?.id, 'phrase-2');
    expect(controller.learningProgress.learnedPhraseCount, 2);
    expect(controller.learningProgress.percentage, closeTo(33.333, 0.01));
  });

  test('recalculates progress against the current phrase count', () async {
    final _MemoryLearningProgressRepository progressRepository =
        _MemoryLearningProgressRepository()
          ..learnedIds.addAll(<String>{'phrase-1', 'phrase-3'});
    final LearningController controller = _createController(
      progressRepository: progressRepository,
      phrases: _phrases.take(2).toList(growable: false),
    );

    await controller.loadPhrases();

    expect(controller.learningProgress.totalPhraseCount, 2);
    expect(controller.learningProgress.learnedPhraseCount, 1);
    expect(controller.learningProgress.percentage, 25);
    expect(controller.currentPhrase?.id, 'phrase-2');
  });

  test(
    'retries are idempotent and only approved phrases increase progress',
    () async {
      final _MemoryLearningProgressRepository progressRepository =
          _MemoryLearningProgressRepository();
      final _FakeVoicePracticeService voiceService =
          _FakeVoicePracticeService();
      final LearningController controller = _createController(
        progressRepository: progressRepository,
        voiceService: voiceService,
      );

      await controller.loadPhrases();

      await _attempt(controller, voiceService, 'I am here.');
      expect(controller.learningProgress.learnedPhraseCount, 1);
      expect(progressRepository.markCount, 1);

      await _attempt(controller, voiceService, 'I am here.');
      expect(controller.learningProgress.learnedPhraseCount, 1);
      expect(progressRepository.markCount, 1);

      await controller.moveToPhrase(1);
      await _attempt(controller, voiceService, 'wrong words');
      expect(controller.learningProgress.learnedPhraseCount, 1);
      expect(controller.isFirstStageComplete, isFalse);

      await _attempt(controller, voiceService, 'I am here.');
      await controller.moveToPhrase(2);
      await _attempt(controller, voiceService, 'I am here.');

      expect(controller.learningProgress.learnedPhraseCount, 3);
      expect(controller.learningProgress.percentage, 50);
      expect(controller.isFirstStageComplete, isTrue);
      expect(progressRepository.markCount, 3);
    },
  );

  test(
    'recognition failure does not alter previously saved progress',
    () async {
      final _MemoryLearningProgressRepository progressRepository =
          _MemoryLearningProgressRepository()..learnedIds.add('phrase-1');
      final _FakeVoicePracticeService voiceService = _FakeVoicePracticeService()
        ..transcriptionError = Exception('recognition failed');
      final LearningController controller = _createController(
        progressRepository: progressRepository,
        voiceService: voiceService,
      );

      await controller.loadPhrases();
      await controller.startVoiceRecording();
      await controller.finishVoiceRecording();

      expect(controller.currentPhrase?.id, 'phrase-2');
      expect(controller.learningProgress.learnedPhraseCount, 1);
      expect(controller.phraseAttemptResult.value, isNull);
      expect(controller.voicePracticeStatus.value, VoicePracticeStatus.failed);
    },
  );

  test('silent recording does not change learned phrase progress', () async {
    final _MemoryLearningProgressRepository progressRepository =
        _MemoryLearningProgressRepository();
    final _FakeVoicePracticeService voiceService = _FakeVoicePracticeService()
      ..transcriptionError = const VoicePracticeException(
        VoicePracticeFailure.silentAudio,
      );
    final LearningController controller = _createController(
      progressRepository: progressRepository,
      voiceService: voiceService,
    );

    await controller.loadPhrases();
    await controller.startVoiceRecording();
    await controller.finishVoiceRecording();

    expect(controller.learningProgress.learnedPhraseCount, 0);
    expect(progressRepository.markCount, 0);
    expect(controller.phraseAttemptResult.value, isNull);
    expect(controller.voicePracticeStatus.value, VoicePracticeStatus.failed);
  });
}

Future<void> _attempt(
  LearningController controller,
  _FakeVoicePracticeService voiceService,
  String transcript,
) async {
  voiceService.transcript = transcript;
  await controller.startVoiceRecording();
  await controller.finishVoiceRecording();
}

LearningController _createController({
  required _MemoryLearningProgressRepository progressRepository,
  _FakeVoicePracticeService? voiceService,
  List<Phrase> phrases = _phrases,
}) {
  return LearningController(
    song: _song,
    songRepository: _FakeSongRepository(phrases),
    learningProgressRepository: progressRepository,
    audioPlayer: _FakeAudioService(),
    phraseAttemptEvaluator: const WordAlignmentPhraseAttemptEvaluator(),
    voicePracticeService: voiceService ?? _FakeVoicePracticeService(),
    ttsService: _FakeTtsService(),
  );
}

const Song _song = Song(
  id: 'song',
  title: 'Song',
  artist: 'Artist',
  coverAssetPath: '',
  audioAssetPath: '',
  metadataAssetPath: '',
);

const List<Phrase> _phrases = <Phrase>[
  Phrase(
    id: 'phrase-1',
    order: 1,
    original: 'I am here.',
    translation: '',
    words: <PhraseWord>[
      PhraseWord(original: 'I', translation: ''),
      PhraseWord(original: 'am', translation: ''),
      PhraseWord(original: 'here.', translation: ''),
    ],
    audioAssetPath: '',
  ),
  Phrase(
    id: 'phrase-2',
    order: 2,
    original: 'I am here.',
    translation: '',
    words: <PhraseWord>[
      PhraseWord(original: 'I', translation: ''),
      PhraseWord(original: 'am', translation: ''),
      PhraseWord(original: 'here.', translation: ''),
    ],
    audioAssetPath: '',
  ),
  Phrase(
    id: 'phrase-3',
    order: 3,
    original: 'I am here.',
    translation: '',
    words: <PhraseWord>[
      PhraseWord(original: 'I', translation: ''),
      PhraseWord(original: 'am', translation: ''),
      PhraseWord(original: 'here.', translation: ''),
    ],
    audioAssetPath: '',
  ),
];

class _FakeSongRepository implements SongRepository {
  const _FakeSongRepository(this.phrases);

  final List<Phrase> phrases;

  @override
  Future<List<Phrase>> getPhrases(Song song) async => phrases;

  @override
  Future<List<Song>> getSongs() async => const <Song>[];
}

class _MemoryLearningProgressRepository implements LearningProgressRepository {
  final Map<String, Set<String>> learnedIdsBySong = <String, Set<String>>{};
  int markCount = 0;

  @override
  Stream<String> get songProgressChanges => const Stream<String>.empty();

  Set<String> get learnedIds =>
      learnedIdsBySong.putIfAbsent(_song.id, () => <String>{});

  @override
  Future<Set<String>> getLearnedPhraseIds(String songId) async =>
      Set<String>.of(learnedIdsBySong[songId] ?? const <String>{});

  @override
  Future<Map<String, Set<String>>> getAllLearnedPhraseIds() async =>
      <String, Set<String>>{
        for (final MapEntry<String, Set<String>> entry
            in learnedIdsBySong.entries)
          entry.key: Set<String>.of(entry.value),
      };

  @override
  Future<void> markPhraseLearned(String songId, String phraseId) async {
    final Set<String> learned = learnedIdsBySong.putIfAbsent(
      songId,
      () => <String>{},
    );
    if (learned.add(phraseId)) {
      markCount++;
    }
  }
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
  String transcript = 'I am here.';
  Exception? transcriptionError;

  @override
  Future<void> startRecording({
    required Duration referenceDuration,
    required void Function() onInterrupted,
    required void Function() onAutoStop,
  }) async {}

  @override
  Future<String> stopAndTranscribe() async {
    if (transcriptionError case final Exception error) {
      throw error;
    }
    return transcript;
  }

  @override
  Future<void> cancelRecording() async {}

  @override
  Future<void> dispose() async {}
}

class _FakeTtsService implements PhraseTtsService {
  @override
  Future<void> speakPhrase(
    String text, {
    required String language,
    required double speed,
  }) async {}

  @override
  Future<void> stop() async {}

  @override
  Future<void> dispose() async {}
}
