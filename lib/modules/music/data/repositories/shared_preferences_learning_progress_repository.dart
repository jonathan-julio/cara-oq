import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/repositories/learning_progress_repository.dart';

class SharedPreferencesLearningProgressRepository
    implements LearningProgressRepository {
  SharedPreferencesLearningProgressRepository({
    Future<SharedPreferences> Function()? preferencesProvider,
  }) : _preferencesProvider =
           preferencesProvider ?? SharedPreferences.getInstance;

  static const String _storageKey = 'cara_oq_learning_progress_v1';

  final Future<SharedPreferences> Function() _preferencesProvider;
  final StreamController<String> _songProgressChanges =
      StreamController<String>.broadcast(sync: true);

  @override
  Stream<String> get songProgressChanges => _songProgressChanges.stream;

  @override
  Future<Set<String>> getLearnedPhraseIds(String songId) async {
    final Map<String, Set<String>> progress = await getAllLearnedPhraseIds();
    return Set<String>.unmodifiable(progress[songId] ?? const <String>{});
  }

  @override
  Future<Map<String, Set<String>>> getAllLearnedPhraseIds() async {
    final SharedPreferences preferences = await _preferencesProvider();
    final String? encoded = preferences.getString(_storageKey);
    if (encoded == null) {
      return const <String, Set<String>>{};
    }

    final Object? decoded = jsonDecode(encoded);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException(
        'O progresso local possui um formato inválido.',
      );
    }

    final Map<String, Set<String>> progress = <String, Set<String>>{};
    for (final MapEntry<String, dynamic> entry in decoded.entries) {
      final Object? phraseIds = entry.value;
      if (phraseIds is! List<dynamic> ||
          phraseIds.any((dynamic id) => id is! String)) {
        throw const FormatException(
          'A lista local de frases aprendidas possui um formato inválido.',
        );
      }
      progress[entry.key] = Set<String>.from(phraseIds.cast<String>());
    }
    return Map<String, Set<String>>.unmodifiable(progress);
  }

  @override
  Future<void> markPhraseLearned(String songId, String phraseId) async {
    final Map<String, Set<String>> storedProgress =
        await getAllLearnedPhraseIds();
    final Map<String, Set<String>> progress = <String, Set<String>>{
      for (final MapEntry<String, Set<String>> entry in storedProgress.entries)
        entry.key: <String>{...entry.value},
    };
    final Set<String> phraseIds = <String>{...?progress[songId]}..add(phraseId);
    progress[songId] = phraseIds;

    final SharedPreferences preferences = await _preferencesProvider();
    final bool saved = await preferences.setString(
      _storageKey,
      jsonEncode(
        progress.map(
          (String id, Set<String> phrases) =>
              MapEntry<String, List<String>>(id, phrases.toList()..sort()),
        ),
      ),
    );
    if (!saved) {
      throw StateError('Não foi possível salvar o progresso local.');
    }
    _songProgressChanges.add(songId);
  }
}
