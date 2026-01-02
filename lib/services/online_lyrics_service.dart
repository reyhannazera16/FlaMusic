import 'dart:convert';
import 'package:http/http.dart' as http;
import '../domain/entities/lyric_line.dart';

class OnlineLyricsService {
  static const String _baseUrl = 'https://api.lyrics.ovh/v1';
  static const Duration _timeout = Duration(seconds: 10);

  /// Fetch lyrics from lyrics.ovh API
  static Future<LyricsData?> fetchLyrics(
    String artist,
    String title, {
    Duration? songDuration,
  }) async {
    try {
      // Clean and format the artist and title
      final cleanArtist = _cleanSearchString(artist);
      final cleanTitle = _cleanSearchString(title);

      print('DEBUG: Fetching lyrics for: $cleanArtist - $cleanTitle');

      final url = Uri.parse('$_baseUrl/$cleanArtist/$cleanTitle');

      final response = await http.get(url).timeout(_timeout);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final lyricsText = data['lyrics'] as String?;

        if (lyricsText != null && lyricsText.isNotEmpty) {
          print('DEBUG: Successfully fetched lyrics from API');
          return _parseLyricsText(
            lyricsText,
            cleanArtist,
            cleanTitle,
            songDuration,
          );
        } else {
          print('DEBUG: Empty lyrics returned from API');
          return null;
        }
      } else {
        print('DEBUG: API request failed with status: ${response.statusCode}');
        return await _tryAlternativeServices(
          cleanArtist,
          cleanTitle,
          songDuration,
        );
      }
    } catch (e) {
      print('DEBUG: Error fetching lyrics: $e');
      return await _tryAlternativeServices(artist, title, songDuration);
    }
  }

  /// Try alternative lyrics sources
  static Future<LyricsData?> _tryAlternativeServices(
    String artist,
    String title, [
    Duration? songDuration,
  ]) async {
    try {
      // Try with Genius-style API or other services
      return await _fetchFromAlternativeAPI(artist, title, songDuration);
    } catch (e) {
      print('DEBUG: Alternative services also failed: $e');
      return _createFallbackLyrics(artist, title, songDuration);
    }
  }

  /// Alternative API implementation (can be extended)
  static Future<LyricsData?> _fetchFromAlternativeAPI(
    String artist,
    String title, [
    Duration? songDuration,
  ]) async {
    // Placeholder for additional APIs like Genius, AZLyrics scraper, etc.
    // For now, return null to fallback to local lyrics
    return null;
  }

  /// Clean search strings for better API matching
  static String _cleanSearchString(String input) {
    return input
        .toLowerCase()
        .replaceAll(RegExp(r'\(.*?\)'), '') // Remove parentheses content
        .replaceAll(RegExp(r'\[.*?\]'), '') // Remove brackets content
        .replaceAll(RegExp(r'[^a-zA-Z0-9\s]'), '') // Remove special characters
        .replaceAll(RegExp(r'\s+'), ' ') // Multiple spaces to single
        .trim();
  }

  /// Parse lyrics text into structured format with intelligent timing
  static LyricsData _parseLyricsText(
    String lyricsText,
    String artist,
    String title, [
    Duration? songDuration,
  ]) {
    final lines = lyricsText
        .split('\n')
        .where((line) => line.trim().isNotEmpty)
        .toList();

    final lyricLines = <LyricLine>[];

    if (lines.isEmpty) {
      return LyricsData(artist: artist, title: title, lines: lyricLines);
    }

    // Use actual song duration if available, otherwise estimate
    final durationSeconds =
        songDuration?.inSeconds.toDouble() ?? 210.0; // 3.5 minutes default
    final totalLines = lines.length;

    for (int i = 0; i < lines.length; i++) {
      final line = lines[i].trim();
      if (line.isNotEmpty) {
        // More intelligent timing estimation
        double progress = i / (totalLines - 1);

        // Use logarithmic distribution (slower start, faster end)
        // This matches typical song structure better
        double adjustedProgress = _calculateSongProgress(progress);

        // Calculate timestamp based on adjusted progress
        final seconds = (adjustedProgress * durationSeconds).round();
        final timestamp = Duration(seconds: seconds);

        lyricLines.add(
          LyricLine(text: line, timestamp: timestamp, isActive: false),
        );
      }
    }

    return LyricsData(artist: artist, title: title, lines: lyricLines);
  }

  /// Calculate more realistic song progress distribution
  static double _calculateSongProgress(double linearProgress) {
    // Songs typically have:
    // - Slower intro (0-10%)
    // - Steady verses (10-80%)
    // - Quick outro (80-100%)

    if (linearProgress <= 0.1) {
      // Intro: slower progression (0-15 seconds)
      return linearProgress * 0.5;
    } else if (linearProgress <= 0.8) {
      // Main content: normal progression
      double adjusted = 0.05 + (linearProgress - 0.1) * 1.2;
      return adjusted.clamp(0.0, 0.9);
    } else {
      // Outro: faster progression
      double adjusted = 0.89 + (linearProgress - 0.8) * 0.55;
      return adjusted.clamp(0.9, 1.0);
    }
  }

  /// Create fallback lyrics when online fetch fails
  static LyricsData _createFallbackLyrics(
    String artist,
    String title, [
    Duration? songDuration,
  ]) {
    print('DEBUG: Creating fallback lyrics for: $artist - $title');

    final fallbackLines = [
      LyricLine(
        text: '🎵 $title',
        timestamp: const Duration(seconds: 0),
        isActive: false,
      ),
      LyricLine(
        text: 'by $artist',
        timestamp: const Duration(seconds: 5),
        isActive: false,
      ),
      LyricLine(
        text: '',
        timestamp: const Duration(seconds: 10),
        isActive: false,
      ),
      LyricLine(
        text: 'Lyrics not available online',
        timestamp: const Duration(seconds: 15),
        isActive: false,
      ),
      LyricLine(
        text: 'Enjoy the music! 🎶',
        timestamp: const Duration(seconds: 20),
        isActive: false,
      ),
    ];

    return LyricsData(artist: artist, title: title, lines: fallbackLines);
  }

  /// Check if internet connection is available
  static Future<bool> hasInternetConnection() async {
    try {
      final response = await http
          .get(Uri.parse('https://www.google.com'))
          .timeout(const Duration(seconds: 3));
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }
}
