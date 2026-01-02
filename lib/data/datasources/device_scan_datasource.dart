import 'package:on_audio_query/on_audio_query.dart';
import '../models/song_model.dart' as app_models;
import '../../utils/permissions.dart';

class DeviceScanDataSource {
  final OnAudioQuery _audioQuery = OnAudioQuery();

  Future<List<app_models.SongModel>> querySongs() async {
    print('DEBUG: Starting querySongs...');
    final hasPermission = await PermissionUtils.hasRequiredPermissions();
    print('DEBUG: Permission granted: $hasPermission');

    if (!hasPermission) {
      print('DEBUG: No permission, returning empty list');
      return [];
    }

    try {
      print('DEBUG: Querying songs from device...');
      final songs = await _audioQuery.querySongs(
        sortType: SongSortType.DISPLAY_NAME,
        uriType: UriType.EXTERNAL,
      );

      print('DEBUG: Found ${songs.length} songs on device');

      return songs
          .map(
            (song) => app_models.SongModel(
              id: song.id,
              title: song.title,
              artist: song.artist ?? 'Unknown Artist',
              album: song.album ?? 'Unknown Album',
              uri: song.uri ?? '',
              duration: song.duration,
              albumId: song.albumId,
            ),
          )
          .toList();
    } catch (e) {
      print('Error querying songs: $e');
      return [];
    }
  }

  Future<List<AlbumModel>> queryAlbums() async {
    final hasPermission = await PermissionUtils.hasRequiredPermissions();
    if (!hasPermission) {
      return [];
    }

    try {
      return await _audioQuery.queryAlbums(
        sortType: AlbumSortType.ALBUM,
        uriType: UriType.EXTERNAL,
      );
    } catch (e) {
      print('Error querying albums: $e');
      return [];
    }
  }

  Future<List<ArtistModel>> queryArtists() async {
    final hasPermission = await PermissionUtils.hasRequiredPermissions();
    if (!hasPermission) {
      return [];
    }

    try {
      return await _audioQuery.queryArtists(
        sortType: ArtistSortType.ARTIST,
        uriType: UriType.EXTERNAL,
      );
    } catch (e) {
      print('Error querying artists: $e');
      return [];
    }
  }
}
