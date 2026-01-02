import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/playlist_model.dart';

class LocalStorageDataSource {
  static const String _playlistsKey = 'playlists';
  static const String _favoritesKey = 'favorites';
  static const String _recentlyPlayedKey = 'recently_played';
  static const String _mostPlayedKey = 'most_played';

  // Playlists
  Future<List<PlaylistModel>> getPlaylists() async {
    final prefs = await SharedPreferences.getInstance();
    final playlistsJson = prefs.getString(_playlistsKey);

    print('DEBUG: Loading playlists from storage. JSON: $playlistsJson');
    if (playlistsJson == null) return [];

    final List<dynamic> playlistsList = json.decode(playlistsJson);
    final playlists = playlistsList
        .map((json) => PlaylistModel.fromJson(json))
        .toList();
    print('DEBUG: Loaded ${playlists.length} playlists');
    return playlists;
  }

  Future<void> savePlaylists(List<PlaylistModel> playlists) async {
    final prefs = await SharedPreferences.getInstance();
    final playlistsJson = json.encode(
      playlists.map((playlist) => playlist.toJson()).toList(),
    );
    print('DEBUG: Saving ${playlists.length} playlists. JSON: $playlistsJson');
    await prefs.setString(_playlistsKey, playlistsJson);
    print('DEBUG: Playlists saved successfully');
  }

  // Favorites
  Future<List<int>> getFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs
            .getStringList(_favoritesKey)
            ?.map((e) => int.parse(e))
            .toList() ??
        [];
  }

  Future<void> saveFavorites(List<int> favorites) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _favoritesKey,
      favorites.map((e) => e.toString()).toList(),
    );
  }

  // Recently Played
  Future<List<int>> getRecentlyPlayed() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs
            .getStringList(_recentlyPlayedKey)
            ?.map((e) => int.parse(e))
            .toList() ??
        [];
  }

  Future<void> saveRecentlyPlayed(List<int> songIds) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _recentlyPlayedKey,
      songIds.map((e) => e.toString()).toList(),
    );
  }

  // Most Played (songId -> playCount)
  Future<Map<int, int>> getMostPlayed() async {
    final prefs = await SharedPreferences.getInstance();
    final mostPlayedJson = prefs.getString(_mostPlayedKey);

    if (mostPlayedJson == null) return {};

    final Map<String, dynamic> data = json.decode(mostPlayedJson);
    return data.map((key, value) => MapEntry(int.parse(key), value as int));
  }

  Future<void> saveMostPlayed(Map<int, int> mostPlayed) async {
    final prefs = await SharedPreferences.getInstance();
    final mostPlayedJson = json.encode(
      mostPlayed.map((key, value) => MapEntry(key.toString(), value)),
    );
    await prefs.setString(_mostPlayedKey, mostPlayedJson);
  }
}
