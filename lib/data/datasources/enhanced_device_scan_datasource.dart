import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../models/song_model.dart' as app_models;
import '../../utils/permissions.dart';

class EnhancedDeviceScanDataSource {
  Future<List<app_models.SongModel>> querySongs() async {
    print('DEBUG: Starting enhanced querySongs...');
    final hasPermission = await PermissionUtils.hasRequiredPermissions();
    print('DEBUG: Permission granted: $hasPermission');

    if (!hasPermission) {
      print('DEBUG: No permission, returning sample songs for demo');
      return _getSampleSongs();
    }

    try {
      print('DEBUG: Scanning device for music files...');
      final songs = await _scanDeviceForMusic();
      print('DEBUG: Found ${songs.length} songs on device');

      if (songs.isEmpty) {
        print('DEBUG: No songs found, returning sample songs');
        return _getSampleSongs();
      }

      return songs;
    } catch (e) {
      print('Error scanning device: $e');
      print('DEBUG: Fallback to sample songs');
      return _getSampleSongs();
    }
  }

  Future<List<app_models.SongModel>> _scanDeviceForMusic() async {
    final List<app_models.SongModel> allSongs = [];
    final Map<String, String> seenFiles =
        {}; // Track filename + size combinations
    int totalScanned = 0;

    try {
      // Get common music directories
      final musicDirectories = await _getMusicDirectories();

      for (final directory in musicDirectories) {
        if (await directory.exists()) {
          print('DEBUG: Scanning directory: ${directory.path}');
          final songs = await _scanDirectory(directory);
          print('DEBUG: Found ${songs.length} files in ${directory.path}');
          totalScanned += songs.length;

          // Filter out duplicates based on filename and file size
          for (final song in songs) {
            final file = File(song.uri);
            if (await file.exists()) {
              final fileName = file.uri.pathSegments.last;
              final fileSize = await file.length();
              final uniqueKey = '$fileName-$fileSize';

              if (!seenFiles.containsKey(uniqueKey)) {
                seenFiles[uniqueKey] = song.uri;
                allSongs.add(song);
              } else {
                print(
                  'DEBUG: Skipping duplicate file: $fileName (already seen)',
                );
              }
            }
          }
        }
      }

      print(
        'DEBUG: Total files scanned: $totalScanned, Unique files: ${allSongs.length}',
      );

      // Re-assign IDs sequentially after deduplication
      for (int i = 0; i < allSongs.length; i++) {
        final song = allSongs[i];
        allSongs[i] = app_models.SongModel(
          id: i + 1, // Sequential ID starting from 1
          title: song.title,
          artist: song.artist,
          album: song.album,
          uri: song.uri,
          duration: song.duration,
          albumId: song.albumId,
        );
      }
    } catch (e) {
      print('Error in _scanDeviceForMusic: $e');
    }

    return allSongs;
  }

  Future<List<Directory>> _getMusicDirectories() async {
    final List<Directory> directories = [];

    try {
      // External storage directories
      final externalDir = await getExternalStorageDirectory();
      if (externalDir != null) {
        // Common music paths on Android
        final musicPaths = [
          '${externalDir.path}/Music',
          '/storage/emulated/0/Music',
          '/storage/emulated/0/Download',
          '/sdcard/Music',
          '/sdcard/Download',
        ];

        for (final path in musicPaths) {
          final dir = Directory(path);
          if (await dir.exists()) {
            directories.add(dir);
          }
        }
      }
    } catch (e) {
      print('Error getting music directories: $e');
    }

    return directories;
  }

  Future<List<app_models.SongModel>> _scanDirectory(Directory directory) async {
    final List<app_models.SongModel> songs = [];
    int songId = 1;

    try {
      await for (final entity in directory.list(recursive: true)) {
        if (entity is File) {
          final fileName = entity.path.toLowerCase();
          if (_isMusicFile(fileName)) {
            final song = await _createSongFromFile(entity, songId++);
            if (song != null) {
              songs.add(song);
            }
          }
        }
      }
    } catch (e) {
      print('Error scanning directory ${directory.path}: $e');
    }

    return songs;
  }

  bool _isMusicFile(String filePath) {
    final musicExtensions = ['.mp3', '.m4a', '.aac', '.wav', '.flac', '.ogg'];
    return musicExtensions.any((ext) => filePath.endsWith(ext));
  }

  Future<app_models.SongModel?> _createSongFromFile(File file, int id) async {
    try {
      final fileName = file.uri.pathSegments.last;
      final nameWithoutExt = fileName.replaceAll(RegExp(r'\.[^.]+$'), '');

      // Try to parse artist and title from filename
      final parts = nameWithoutExt.split(' - ');
      String artist = 'Unknown Artist';
      String title = nameWithoutExt;

      if (parts.length >= 2) {
        artist = parts[0].trim();
        title = parts.sublist(1).join(' - ').trim();
      }

      final stat = await file.stat();
      final duration = _estimateDuration(stat.size);

      return app_models.SongModel(
        id: id,
        title: title,
        artist: artist,
        album: 'Local Music',
        uri: file.path,
        duration: duration,
        albumId: 1,
      );
    } catch (e) {
      print('Error creating song from file ${file.path}: $e');
      return null;
    }
  }

  int _estimateDuration(int fileSize) {
    // Rough estimation: ~1MB per minute for average quality MP3
    final minutes = (fileSize / (1024 * 1024)).round();
    return minutes * 60 * 1000; // Convert to milliseconds
  }

  List<app_models.SongModel> _getSampleSongs() {
    // Sample songs for demo when no local music is found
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
    return [];
  }

  Future<List<dynamic>> queryArtists() async {
    return [];
  }
}
