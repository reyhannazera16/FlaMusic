// import 'package:file_picker/file_picker.dart';
import '../models/song_model.dart' as app_models;
import '../../utils/permissions.dart';

class AlternativeDeviceScanDataSource {
  Future<List<app_models.SongModel>> querySongs() async {
    final hasPermission = await PermissionUtils.hasRequiredPermissions();
    if (!hasPermission) {
      return [];
    }

    try {
      // For demo purposes, return some sample songs
      // In production, this would scan actual device folders
      return _getSampleSongs();
    } catch (e) {
      print('Error querying songs: $e');
      return [];
    }
  }

  List<app_models.SongModel> _getSampleSongs() {
    // Sample songs for demo purposes - simulating device music library
    return [
      app_models.SongModel(
        id: 1,
        title: 'Beautiful Day',
        artist: 'Demo Artist',
        album: 'Demo Album',
        uri: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-1.mp3',
        duration: 180000, // 3 minutes
        albumId: 1,
      ),
      app_models.SongModel(
        id: 2,
        title: 'Relaxing Music',
        artist: 'Demo Artist',
        album: 'Demo Album',
        uri: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-2.mp3',
        duration: 210000, // 3.5 minutes
        albumId: 1,
      ),
      app_models.SongModel(
        id: 3,
        title: 'Upbeat Song',
        artist: 'Another Artist',
        album: 'Another Album',
        uri: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-3.mp3',
        duration: 195000, // 3.25 minutes
        albumId: 2,
      ),
      app_models.SongModel(
        id: 4,
        title: 'Classical Piece',
        artist: 'Orchestra Demo',
        album: 'Classical Collection',
        uri: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-4.mp3',
        duration: 240000, // 4 minutes
        albumId: 3,
      ),
      app_models.SongModel(
        id: 5,
        title: 'Jazz Melody',
        artist: 'Jazz Ensemble',
        album: 'Jazz Collection',
        uri: 'https://www.soundhelix.com/examples/mp3/SoundHelix-Song-5.mp3',
        duration: 200000, // 3.33 minutes
        albumId: 4,
      ),
    ];
  }

  Future<List<dynamic>> queryAlbums() async {
    // Return empty for now - implement later
    return [];
  }

  Future<List<dynamic>> queryArtists() async {
    // Return empty for now - implement later
    return [];
  }
}
