import 'package:uuid/uuid.dart';
import '../../domain/entities/song.dart';
import '../../domain/entities/playlist.dart';
import '../../domain/repositories/audio_repository.dart';
// import '../datasources/device_scan_datasource.dart';
import '../datasources/enhanced_device_scan_datasource.dart';
import '../datasources/local_storage_datasource.dart';
import '../models/playlist_model.dart';

class AudioRepositoryImpl implements AudioRepository {
  final EnhancedDeviceScanDataSource _deviceScanDataSource;
  final LocalStorageDataSource _localStorageDataSource;
  final Uuid _uuid = const Uuid();

  AudioRepositoryImpl({
    required EnhancedDeviceScanDataSource deviceScanDataSource,
    required LocalStorageDataSource localStorageDataSource,
  }) : _deviceScanDataSource = deviceScanDataSource,
       _localStorageDataSource = localStorageDataSource;

  List<Song> _cachedSongs = [];
  bool _isLoading = false;

  @override
  Future<List<Song>> getAllSongs() async {
    print(
      'DEBUG: getAllSongs called, cached songs count: ${_cachedSongs.length}',
    );

    // Return cached immediately if available
    if (_cachedSongs.isNotEmpty) {
      print('DEBUG: Returning cached songs (${_cachedSongs.length})');
      return _cachedSongs;
    }

    // Prevent concurrent calls
    if (_isLoading) {
      print('DEBUG: Already loading, waiting...');
      // Wait a bit and return cached if available
      await Future.delayed(const Duration(milliseconds: 100));
      if (_cachedSongs.isNotEmpty) return _cachedSongs;
    }

    _isLoading = true;
    try {
      print('DEBUG: Cache empty, querying from datasource...');
      final songs = await _deviceScanDataSource.querySongs();
      print('DEBUG: Got ${songs.length} songs from datasource');
      _cachedSongs = songs.cast<Song>();

      // Debug: Check for duplicate IDs or titles
      final ids = _cachedSongs.map((s) => s.id).toList();
      final uniqueIds = ids.toSet();
      final titles = _cachedSongs.map((s) => s.title).toList();
      final uniqueTitles = titles.toSet();

      if (ids.length != uniqueIds.length) {
        print(
          'DEBUG: WARNING - Found duplicate IDs! Total: ${ids.length}, Unique: ${uniqueIds.length}',
        );
      } else if (titles.length != uniqueTitles.length) {
        print(
          'DEBUG: WARNING - Found duplicate titles! Total: ${titles.length}, Unique: ${uniqueTitles.length}',
        );
        // Log duplicate titles for debugging
        final duplicates = <String>[];
        final seen = <String>{};
        for (final title in titles) {
          if (seen.contains(title)) {
            duplicates.add(title);
          } else {
            seen.add(title);
          }
        }
        print('DEBUG: Duplicate titles: $duplicates');
      } else {
        print(
          'DEBUG: All song IDs and titles are unique (${uniqueIds.length})',
        );
      }

      return _cachedSongs;
    } finally {
      _isLoading = false;
    }
  }

  void clearCache() {
    print('DEBUG: Clearing songs cache');
    _cachedSongs.clear();
  }

  @override
  Future<List<Song>> searchSongs(String query) async {
    final allSongs = await getAllSongs();
    final queryLower = query.toLowerCase();

    return allSongs
        .where(
          (song) =>
              song.title.toLowerCase().contains(queryLower) ||
              song.artist.toLowerCase().contains(queryLower) ||
              song.album.toLowerCase().contains(queryLower),
        )
        .toList();
  }

  @override
  Future<List<Playlist>> getPlaylists() async {
    final playlistModels = await _localStorageDataSource.getPlaylists();
    return playlistModels.cast<Playlist>();
  }

  @override
  Future<void> createPlaylist(String name) async {
    print('DEBUG: Creating playlist with name: $name');
    final playlists = await _localStorageDataSource.getPlaylists();
    print('DEBUG: Current playlists count: ${playlists.length}');

    final newPlaylist = PlaylistModel(
      id: _uuid.v4(),
      name: name,
      songIds: [],
      createdAt: DateTime.now(),
    );

    playlists.add(newPlaylist);
    await _localStorageDataSource.savePlaylists(playlists);
    print(
      'DEBUG: Playlist created successfully. New count: ${playlists.length}',
    );
  }

  @override
  Future<void> deletePlaylist(String playlistId) async {
    final playlists = await _localStorageDataSource.getPlaylists();
    playlists.removeWhere((playlist) => playlist.id == playlistId);
    await _localStorageDataSource.savePlaylists(playlists);
  }

  @override
  Future<void> addSongToPlaylist(String playlistId, int songId) async {
    print('DEBUG: Adding song $songId to playlist $playlistId');
    final playlists = await _localStorageDataSource.getPlaylists();
    final playlistIndex = playlists.indexWhere((p) => p.id == playlistId);

    print('DEBUG: Found playlist at index: $playlistIndex');
    if (playlistIndex != -1) {
      final playlist = playlists[playlistIndex];
      print('DEBUG: Current songs in playlist: ${playlist.songIds}');

      if (!playlist.songIds.contains(songId)) {
        final updatedPlaylist = PlaylistModel(
          id: playlist.id,
          name: playlist.name,
          songIds: [...playlist.songIds, songId],
          createdAt: playlist.createdAt,
        );
        playlists[playlistIndex] = updatedPlaylist;
        await _localStorageDataSource.savePlaylists(playlists);
        print(
          'DEBUG: Song added successfully. New songs: ${updatedPlaylist.songIds}',
        );
      } else {
        print('DEBUG: Song already exists in playlist');
      }
    } else {
      print('DEBUG: Playlist not found!');
    }
  }

  @override
  Future<void> removeSongFromPlaylist(String playlistId, int songId) async {
    final playlists = await _localStorageDataSource.getPlaylists();
    final playlistIndex = playlists.indexWhere((p) => p.id == playlistId);

    if (playlistIndex != -1) {
      final playlist = playlists[playlistIndex];
      final updatedSongIds = List<int>.from(playlist.songIds)..remove(songId);
      final updatedPlaylist = PlaylistModel(
        id: playlist.id,
        name: playlist.name,
        songIds: updatedSongIds,
        createdAt: playlist.createdAt,
      );
      playlists[playlistIndex] = updatedPlaylist;
      await _localStorageDataSource.savePlaylists(playlists);
    }
  }

  @override
  Future<List<int>> getFavorites() async {
    return await _localStorageDataSource.getFavorites();
  }

  @override
  Future<void> toggleFavorite(int songId) async {
    final favorites = await _localStorageDataSource.getFavorites();
    if (favorites.contains(songId)) {
      favorites.remove(songId);
    } else {
      favorites.add(songId);
    }
    await _localStorageDataSource.saveFavorites(favorites);
  }

  @override
  Future<List<Song>> getRecentlyPlayed() async {
    final songIds = await _localStorageDataSource.getRecentlyPlayed();
    final allSongs = await getAllSongs();
    return allSongs.where((song) => songIds.contains(song.id)).toList();
  }

  @override
  Future<List<Song>> getMostPlayed() async {
    final mostPlayedMap = await _localStorageDataSource.getMostPlayed();
    final allSongs = await getAllSongs();

    final mostPlayedSongs = allSongs
        .where((song) => mostPlayedMap.containsKey(song.id))
        .toList();

    mostPlayedSongs.sort(
      (a, b) => mostPlayedMap[b.id]!.compareTo(mostPlayedMap[a.id]!),
    );

    return mostPlayedSongs.take(50).toList();
  }

  @override
  Future<void> addToRecentlyPlayed(int songId) async {
    final recentlyPlayed = await _localStorageDataSource.getRecentlyPlayed();
    recentlyPlayed.remove(songId); // Remove if exists
    recentlyPlayed.insert(0, songId); // Add to beginning

    // Keep only last 100 items
    if (recentlyPlayed.length > 100) {
      recentlyPlayed.removeRange(100, recentlyPlayed.length);
    }

    await _localStorageDataSource.saveRecentlyPlayed(recentlyPlayed);
  }

  @override
  Future<void> incrementPlayCount(int songId) async {
    final mostPlayed = await _localStorageDataSource.getMostPlayed();
    mostPlayed[songId] = (mostPlayed[songId] ?? 0) + 1;
    await _localStorageDataSource.saveMostPlayed(mostPlayed);
  }
}
