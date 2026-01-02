import '../entities/song.dart';
import '../entities/playlist.dart';

abstract class AudioRepository {
  Future<List<Song>> getAllSongs();
  Future<List<Song>> searchSongs(String query);

  // Playlists
  Future<List<Playlist>> getPlaylists();
  Future<void> createPlaylist(String name);
  Future<void> deletePlaylist(String playlistId);
  Future<void> addSongToPlaylist(String playlistId, int songId);
  Future<void> removeSongFromPlaylist(String playlistId, int songId);

  // Favorites
  Future<List<int>> getFavorites();
  Future<void> toggleFavorite(int songId);

  // Recently & Most Played
  Future<List<Song>> getRecentlyPlayed();
  Future<List<Song>> getMostPlayed();
  Future<void> addToRecentlyPlayed(int songId);
  Future<void> incrementPlayCount(int songId);
}
