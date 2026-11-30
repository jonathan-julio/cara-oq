class Song {
  const Song({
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
}
