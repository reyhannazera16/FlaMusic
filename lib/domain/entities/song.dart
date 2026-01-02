class Song {
  final int id;
  final String title;
  final String artist;
  final String album;
  final String uri;
  final int? duration;
  final int? albumId;

  const Song({
    required this.id,
    required this.title,
    required this.artist,
    required this.album,
    required this.uri,
    this.duration,
    this.albumId,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Song && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
