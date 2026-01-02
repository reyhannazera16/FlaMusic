import 'package:just_audio/just_audio.dart';
import '../domain/entities/song.dart';

class AudioService {
  static AudioService? _instance;
  static AudioService get instance => _instance ??= AudioService._();

  AudioService._();

  static AudioPlayer? _staticPlayer;
  AudioPlayer get player {
    if (_staticPlayer == null) {
      _staticPlayer = AudioPlayer();
      print('DEBUG: Created new AudioPlayer instance');
    }
    return _staticPlayer!;
  }

  Song? _currentSong;
  Song? get currentSong => _currentSong;

  bool _isInitialized = false;
  bool get isInitialized => _isInitialized;

  Future<void> initialize() async {
    if (_isInitialized) {
      print('DEBUG: AudioService already initialized');
      return;
    }

    try {
      // Just reference the player to create it
      player;
      _isInitialized = true;
      print('DEBUG: AudioService initialized successfully');
    } catch (e) {
      print('DEBUG: AudioService initialization failed: $e');
    }
  }

  Future<void> dispose() async {
    // Don't dispose the static player - keep it alive for app lifetime
    print('DEBUG: AudioService dispose called - keeping player alive');
  }

  Future<bool> playSong(Song song) async {
    try {
      await initialize();

      print('DEBUG: AudioService playing: ${song.title}');

      // Stop current playback
      try {
        await player.stop();
      } catch (e) {
        print('DEBUG: Stop failed (expected): $e');
      }

      // Set new source
      if (song.uri.startsWith('http')) {
        await player.setUrl(song.uri);
      } else {
        await player.setFilePath(song.uri);
      }

      // Start playback
      await player.play();

      _currentSong = song;
      print('DEBUG: AudioService playback started successfully');
      return true;
    } catch (e) {
      print('DEBUG: AudioService playback failed: $e');
      return false;
    }
  }

  Future<void> play() async {
    try {
      await player.play();
    } catch (e) {
      print('DEBUG: AudioService play failed: $e');
    }
  }

  Future<void> pause() async {
    try {
      await player.pause();
    } catch (e) {
      print('DEBUG: AudioService pause failed: $e');
    }
  }

  Future<void> seek(Duration position) async {
    try {
      await player.seek(position);
    } catch (e) {
      print('DEBUG: AudioService seek failed: $e');
    }
  }
}
