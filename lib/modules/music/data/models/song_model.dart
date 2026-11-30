import '../../domain/entities/song.dart';

class SongModel {
  const SongModel({
    required this.id,
    required this.title,
    required this.artist,
    required this.coverAssetPath,
    required this.audioAssetPath,
    required this.metadataAssetPath,
  });

  final String id;
  final String title;
  final String artist;
  final String coverAssetPath;
  final String audioAssetPath;
  final String metadataAssetPath;

  factory SongModel.fromJson(Map<String, Object?> json) {
    return SongModel(
      id: _requiredString(json, 'id'),
      title: _requiredString(json, 'title'),
      artist: _requiredString(json, 'artist'),
      coverAssetPath: _requiredString(json, 'cover'),
      audioAssetPath: _requiredString(json, 'audio'),
      metadataAssetPath: _requiredString(json, 'metadata'),
    );
  }

  Song toEntity() {
    return Song(
      id: id,
      title: title,
      artist: artist,
      coverAssetPath: coverAssetPath,
      audioAssetPath: audioAssetPath,
      metadataAssetPath: metadataAssetPath,
    );
  }

  static String _requiredString(Map<String, Object?> json, String key) {
    final Object? value = json[key];
    if (value is! String || value.trim().isEmpty) {
      throw FormatException('O campo "$key" deve ser um texto não vazio.');
    }
    return value;
  }
}
