import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../domain/entities/song.dart';
import '../../domain/entities/phrase.dart';
import '../../domain/repositories/song_repository.dart';
import '../models/phrase_model.dart';
import '../models/song_model.dart';

class AssetSongRepository implements SongRepository {
  AssetSongRepository({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  static const String catalogAssetPath = 'assets/songs/catalog.json';

  final AssetBundle _bundle;

  @override
  Future<List<Song>> getSongs() async {
    final String catalog = await _loadAsset(catalogAssetPath);
    final Object? decoded = jsonDecode(catalog);
    if (decoded is! Map<String, Object?>) {
      throw const FormatException('O catálogo precisa ser um objeto JSON.');
    }

    final Object? songsValue = decoded['songs'];
    if (songsValue is! List<Object?>) {
      throw const FormatException(
        'O campo "songs" precisa ser uma lista de músicas.',
      );
    }

    return songsValue
        .map((Object? value) {
          if (value is! Map<String, Object?>) {
            throw const FormatException(
              'Cada música do catálogo precisa ser um objeto JSON.',
            );
          }
          return SongModel.fromJson(value).toEntity();
        })
        .toList(growable: false);
  }

  @override
  Future<List<Phrase>> getPhrases(Song song) async {
    final String content = await _loadAsset(song.metadataAssetPath);
    final Object? decoded = jsonDecode(content);
    if (decoded is! Map<String, Object?>) {
      throw const FormatException('Os metadados precisam ser um objeto JSON.');
    }

    final Object? phrasesValue = decoded['phrases'];
    if (phrasesValue is! List<Object?>) {
      throw const FormatException(
        'O campo "phrases" precisa ser uma lista de frases.',
      );
    }

    final List<Phrase> phrases = phrasesValue.map((Object? value) {
      if (value is! Map<String, Object?>) {
        throw const FormatException('Cada frase precisa ser um objeto JSON.');
      }
      return PhraseModel.fromJson(value).toEntity();
    }).toList();
    phrases.sort(
      (Phrase first, Phrase second) => first.order.compareTo(second.order),
    );
    return List<Phrase>.unmodifiable(phrases);
  }

  Future<String> _loadAsset(String path) async {
    try {
      return await _bundle.loadString(path);
    } on FlutterError catch (error) {
      throw FormatException(
        'Não foi possível carregar o asset "$path": ${error.message}',
      );
    }
  }
}
