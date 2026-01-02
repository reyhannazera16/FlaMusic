import '../../domain/entities/song.dart';

class SongModel extends Song {
  const SongModel({
    required super.id,
    required super.title,
    required super.artist,
    required super.album,
    required super.uri,
    super.duration,
    super.albumId,
  });

  factory SongModel.fromAudioModel(dynamic audioModel) {
    return SongModel(
      id: audioModel.id,
      title: audioModel.title,
      artist: audioModel.artist,
      album: audioModel.album,
      uri: audioModel.uri,
      duration: audioModel.duration,
      albumId: audioModel.albumId,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'artist': artist,
      'album': album,
      'uri': uri,
      'duration': duration,
      'albumId': albumId,
    };
  }

  factory SongModel.fromJson(Map<String, dynamic> json) {
    return SongModel(
      id: json['id'],
      title: json['title'],
      artist: json['artist'],
      album: json['album'],
      uri: json['uri'],
      duration: json['duration'],
      albumId: json['albumId'],
    );
  }
}
