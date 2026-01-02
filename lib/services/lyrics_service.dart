import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/entities/lyric_line.dart';
import '../core/providers.dart';
import 'online_lyrics_service.dart';

class LyricsService {
  // Local fallback database for when online service fails
  static final Map<String, List<LyricLine>> _localLyricsDatabase = {
    'kangen band-pujaan hati': [
      LyricLine(timestamp: Duration(seconds: 0), text: '🎵 Instrumental 🎵'),
      LyricLine(
        timestamp: Duration(seconds: 15),
        text: 'Beribu bintang di langit',
      ),
      LyricLine(timestamp: Duration(seconds: 18), text: 'Tak seterang wajahmu'),
      LyricLine(
        timestamp: Duration(seconds: 22),
        text: 'Berjuta bunga di taman',
      ),
      LyricLine(
        timestamp: Duration(seconds: 25),
        text: 'Tak secantik senyummu',
      ),
      LyricLine(
        timestamp: Duration(seconds: 30),
        text: 'Kau adalah pujaan hatiku',
      ),
      LyricLine(
        timestamp: Duration(seconds: 34),
        text: 'Yang selalu ku nantikan',
      ),
      LyricLine(
        timestamp: Duration(seconds: 38),
        text: 'Kau adalah cahaya hidupku',
      ),
      LyricLine(
        timestamp: Duration(seconds: 42),
        text: 'Yang takkan pernah redup',
      ),
    ],
    'kangen band-kembalilah padaku': [
      LyricLine(timestamp: Duration(seconds: 0), text: '🎵 Instrumental 🎵'),
      LyricLine(
        timestamp: Duration(seconds: 20),
        text: 'Kembalilah padaku sayang',
      ),
      LyricLine(
        timestamp: Duration(seconds: 24),
        text: 'Jangan tinggalkan diriku',
      ),
      LyricLine(
        timestamp: Duration(seconds: 28),
        text: 'Ku tak sanggup menjalani',
      ),
      LyricLine(
        timestamp: Duration(seconds: 32),
        text: 'Hari-hari tanpa dirimu',
      ),
      LyricLine(
        timestamp: Duration(seconds: 36),
        text: 'Kembalilah padaku sayang',
      ),
      LyricLine(
        timestamp: Duration(seconds: 40),
        text: 'Hapuskan semua kesalahan',
      ),
    ],
  };

  /// Main method to fetch lyrics - tries online first, then fallback to local
  Future<LyricsData> fetchLyrics(
    String artist,
    String title, {
    Duration? songDuration,
  }) async {
    try {
      print('DEBUG: Fetching lyrics for $artist - $title');

      // First, try online lyrics service
      final onlineLyrics = await OnlineLyricsService.fetchLyrics(
        artist,
        title,
        songDuration: songDuration,
      );
      if (onlineLyrics != null && onlineLyrics.lines.isNotEmpty) {
        print('DEBUG: Successfully got online lyrics');
        return onlineLyrics;
      }

      print('DEBUG: Online service failed/empty, trying local database');

      // Fallback to local database
      final localLyrics = await _getLocalLyrics(artist, title);
      if (localLyrics != null) {
        print('DEBUG: Found lyrics in local database');
        return localLyrics;
      }

      print('DEBUG: No lyrics found anywhere, creating fallback');
      return _createFallbackLyrics(artist, title);
    } catch (e) {
      print('DEBUG: Error fetching lyrics: $e');
      return _createFallbackLyrics(artist, title);
    }
  }

  /// Try to get lyrics from local database
  Future<LyricsData?> _getLocalLyrics(String artist, String title) async {
    // Simulate small delay for consistency
    await Future.delayed(const Duration(milliseconds: 200));

    final key = _createLyricsKey(artist, title);
    print('DEBUG: Looking for local lyrics with key: $key');

    // Check for exact match first
    if (_localLyricsDatabase.containsKey(key)) {
      return LyricsData(
        artist: artist,
        title: title,
        lines: _localLyricsDatabase[key]!,
      );
    }

    // Try partial matching
    for (final dbKey in _localLyricsDatabase.keys) {
      if (key.contains(dbKey) || dbKey.contains(key)) {
        return LyricsData(
          artist: artist,
          title: title,
          lines: _localLyricsDatabase[dbKey]!,
        );
      }
    }

    return null;
  }

  /// Create a standardized key for lyrics lookup
  String _createLyricsKey(String artist, String title) {
    return '${artist.toLowerCase()}-${title.toLowerCase()}'
        .replaceAll(RegExp(r'\(.*?\)'), '') // Remove parentheses content
        .replaceAll(RegExp(r'\[.*?\]'), '') // Remove brackets content
        .replaceAll(
          RegExp(r'[^a-z0-9\-\s]'),
          '',
        ) // Keep only alphanumeric, hyphen, space
        .replaceAll(RegExp(r'\s+'), ' ') // Multiple spaces to single
        .trim()
        .replaceAll(' ', '-'); // Spaces to hyphens
  }

  /// Create fallback lyrics when no lyrics are found
  LyricsData _createFallbackLyrics(String artist, String title) {
    return LyricsData(
      artist: artist,
      title: title,
      lines: [
        LyricLine(timestamp: Duration.zero, text: '🎵 $title'),
        LyricLine(timestamp: Duration(seconds: 5), text: 'by $artist'),
        LyricLine(timestamp: Duration(seconds: 10), text: ''),
        LyricLine(
          timestamp: Duration(seconds: 15),
          text: 'Lyrics not available',
        ),
        LyricLine(
          timestamp: Duration(seconds: 20),
          text: 'Enjoy the music! 🎶',
        ),
      ],
    );
  }
}

// Provider for lyrics service
final lyricsServiceProvider = Provider<LyricsService>((ref) {
  return LyricsService();
});

// Provider for current lyrics with caching to prevent infinite requests
final currentLyricsProvider = FutureProvider.autoDispose
    .family<LyricsData, String>((ref, songKey) async {
      final lyricsService = ref.read(lyricsServiceProvider);

      // Parse songKey format: "artist|||title"
      final parts = songKey.split('|||');
      if (parts.length != 2) {
        throw Exception('Invalid song key format');
      }

      final artist = parts[0];
      final title = parts[1];

      // Try to get song duration from player state
      Duration? songDuration;
      try {
        final playerState = ref.read(playerProvider);
        if (playerState.duration.inSeconds > 0) {
          songDuration = playerState.duration;
        }
      } catch (e) {
        // Ignore if player state is not available
        print('DEBUG: Could not get song duration from player: $e');
      }

      print(
        'DEBUG: Fetching lyrics for provider key: $songKey (duration: $songDuration)',
      );
      return await lyricsService.fetchLyrics(
        artist,
        title,
        songDuration: songDuration,
      );
    });
