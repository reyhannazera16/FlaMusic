import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:audio_service/audio_service.dart' as audio_svc;
import 'package:just_audio/just_audio.dart';
import '../data/datasources/enhanced_device_scan_datasource.dart';
import '../data/datasources/local_storage_datasource.dart';
import '../data/repositories/audio_repository_impl.dart';
import '../domain/repositories/audio_repository.dart';
import '../domain/entities/song.dart';
import '../domain/entities/playlist.dart';
import '../services/audio_service.dart';
import '../services/audio_enhancement_service.dart';
import '../services/notification_service.dart';
import 'audio_player_handler.dart';

// Enums
enum RepeatMode { none, one, all }

// Theme state enum
enum AppThemeState { system, light, dark }

// Theme Provider with system default
final themeStateProvider = StateProvider<AppThemeState>(
  (ref) => AppThemeState.system,
);

// Computed ThemeMode provider
final themeProvider = Provider<ThemeMode>((ref) {
  final themeState = ref.watch(themeStateProvider);
  switch (themeState) {
    case AppThemeState.system:
      return ThemeMode.system;
    case AppThemeState.light:
      return ThemeMode.light;
    case AppThemeState.dark:
      return ThemeMode.dark;
  }
});

// Data Sources
final deviceScanDataSourceProvider = Provider<EnhancedDeviceScanDataSource>((
  ref,
) {
  return EnhancedDeviceScanDataSource();
});

final localStorageDataSourceProvider = Provider<LocalStorageDataSource>((ref) {
  return LocalStorageDataSource();
});

// Repository
final audioRepositoryProvider = Provider<AudioRepository>((ref) {
  return AudioRepositoryImpl(
    deviceScanDataSource: ref.read(deviceScanDataSourceProvider),
    localStorageDataSource: ref.read(localStorageDataSourceProvider),
  );
});

// Audio Handler
final audioHandlerProvider = FutureProvider<AudioPlayerHandler>((ref) async {
  return await audio_svc.AudioService.init(
    builder: () => AudioPlayerHandler(),
    config: const audio_svc.AudioServiceConfig(
      androidNotificationChannelId: 'com.flamusic.audio',
      androidNotificationChannelName: 'FlaMusic',
      androidNotificationOngoing: true,
    ),
  );
});

// Songs Provider with keepAlive to prevent multiple calls
final songsProvider = FutureProvider<List<Song>>((ref) async {
  ref.keepAlive(); // Prevent disposal and multiple calls
  final repository = ref.read(audioRepositoryProvider);
  return await repository.getAllSongs();
});

// Search Provider
final searchQueryProvider = StateProvider<String>((ref) => '');

final searchResultsProvider = FutureProvider<List<Song>>((ref) async {
  final query = ref.watch(searchQueryProvider);
  if (query.isEmpty) return [];

  final repository = ref.read(audioRepositoryProvider);
  return await repository.searchSongs(query);
});

// Playlists Provider
final playlistsProvider = FutureProvider<List<Playlist>>((ref) async {
  final repository = ref.read(audioRepositoryProvider);
  return await repository.getPlaylists();
});

// Favorites Provider
final favoritesProvider = FutureProvider<List<int>>((ref) async {
  final repository = ref.read(audioRepositoryProvider);
  return await repository.getFavorites();
});

// Play Context Enum untuk mengetahui dari mana lagu diputar
enum PlayContext { songs, playlist, favorites }

// Player State
class PlayerState {
  final Song? currentSong;
  final List<Song> queue;
  final bool isPlaying;
  final Duration position;
  final Duration duration;
  final bool isShuffling;
  final RepeatMode repeatMode;
  final PlayContext? playContext; // Konteks pemutaran
  final String? contextId; // ID playlist jika play dari playlist

  const PlayerState({
    this.currentSong,
    this.queue = const [],
    this.isPlaying = false,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.isShuffling = false,
    this.repeatMode = RepeatMode.none,
    this.playContext,
    this.contextId,
  });

  PlayerState copyWith({
    Song? currentSong,
    List<Song>? queue,
    bool? isPlaying,
    Duration? position,
    Duration? duration,
    bool? isShuffling,
    RepeatMode? repeatMode,
    PlayContext? playContext,
    String? contextId,
  }) {
    return PlayerState(
      currentSong: currentSong ?? this.currentSong,
      queue: queue ?? this.queue,
      isPlaying: isPlaying ?? this.isPlaying,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      isShuffling: isShuffling ?? this.isShuffling,
      repeatMode: repeatMode ?? this.repeatMode,
      playContext: playContext ?? this.playContext,
      contextId: contextId ?? this.contextId,
    );
  }
}

// Player Provider - Uses AudioService singleton
final playerProvider = StateNotifierProvider<PlayerNotifier, PlayerState>((
  ref,
) {
  return PlayerNotifier(ref);
});

class PlayerNotifier extends StateNotifier<PlayerState> {
  final Ref _ref;
  AudioPlayerHandler? _audioHandler;
  final AudioService _audioService = AudioService.instance;
  final AudioEnhancementService _audioEnhancement = AudioEnhancementService();
  final NotificationService _notificationService = NotificationService();
  bool _disposed = false;

  PlayerNotifier(this._ref) : super(const PlayerState()) {
    _initializeService();
  }

  @override
  void dispose() {
    _disposed = true;
    _audioEnhancement.dispose();
    super.dispose();
  }

  bool get mounted => !_disposed;

  // Audio Enhancement getters
  AudioEnhancementService get audioEnhancement => _audioEnhancement;

  Future<void> _initializeService() async {
    await _audioService.initialize();
    _setupAudioPlayer();
    _initAudioHandler();

    // Initialize audio enhancement
    await _audioEnhancement.initializeEnhancement(_audioService.player);
  }

  void _setupAudioPlayer() {
    // Listen to position changes
    _audioService.player.positionStream.listen((position) {
      if (mounted) {
        state = state.copyWith(position: position);
      }
    });

    // Listen to duration changes
    _audioService.player.durationStream.listen((duration) {
      if (mounted && duration != null) {
        state = state.copyWith(duration: duration);
      }
    });

    // Listen to player state changes
    _audioService.player.playerStateStream.listen((playerState) {
      if (mounted) {
        final playing = playerState.playing;
        final processingState = playerState.processingState;

        // Update playing state based on actual player state
        bool isActuallyPlaying =
            playing &&
            (processingState == ProcessingState.ready ||
                processingState == ProcessingState.buffering);

        state = state.copyWith(isPlaying: isActuallyPlaying);

        // Auto-next ketika lagu selesai
        if (processingState == ProcessingState.completed) {
          // Tambahkan delay untuk memastikan lagu benar-benar selesai diputar
          // dan bukan hanya completed karena error loading
          Future.delayed(const Duration(milliseconds: 500), () {
            if (mounted && state.isPlaying) {
              _handleSongCompleted();
            }
          });
        }

        print(
          'DEBUG: Player state updated - playing: $isActuallyPlaying, processingState: $processingState',
        );
      }
    });
  }

  Future<void> _initAudioHandler() async {
    try {
      print('DEBUG: Initializing audio handler...');
      final audioHandlerAsync = _ref.read(audioHandlerProvider);
      print(
        'DEBUG: AudioHandlerProvider state: ${audioHandlerAsync.toString()}',
      );

      audioHandlerAsync.when(
        data: (handler) {
          _audioHandler = handler;
          print(
            'DEBUG: Audio handler initialized successfully - ${handler.runtimeType}',
          );
          print(
            'DEBUG: AudioHandler can create MediaItems and show notifications',
          );
          _listenToAudioHandler();
        },
        loading: () {
          print('DEBUG: Audio handler still loading...');
        },
        error: (error, stack) {
          print('DEBUG: Audio handler error: $error');
          print('DEBUG: Stack: $stack');
        },
      );
    } catch (error, stack) {
      print('Error initializing audio handler: $error');
      print('Stack trace: $stack');
    }
  }

  void _listenToAudioHandler() {
    if (_audioHandler == null) return;

    _audioHandler!.playbackState.listen((playbackState) {
      state = state.copyWith(
        isPlaying: playbackState.playing,
        position: playbackState.position,
      );
    });

    _audioHandler!.mediaItem.listen((mediaItem) {
      if (mediaItem != null) {
        final song = Song(
          id: int.tryParse(mediaItem.extras?['id']?.toString() ?? '0') ?? 0,
          title: mediaItem.title,
          artist: mediaItem.artist ?? 'Unknown Artist',
          album: mediaItem.album ?? 'Unknown Album',
          uri: mediaItem.extras?['uri']?.toString() ?? '',
        );

        state = state.copyWith(
          currentSong: song,
          duration: mediaItem.duration ?? Duration.zero,
        );
      }
    });
  }

  Future<void> playSong(
    Song song, {
    List<Song>? playlist,
    PlayContext? context,
    String? contextId,
  }) async {
    try {
      print('DEBUG: playSong called with: ${song.title}');
      print('DEBUG: Song URI: ${song.uri}');
      print('DEBUG: Play context: $context, contextId: $contextId');

      if (playlist != null) {
        print('DEBUG: Playlist provided with ${playlist.length} songs:');
        for (int i = 0; i < playlist.length; i++) {
          print('  [$i]: ${playlist[i].title} (ID: ${playlist[i].id})');
        }
      }

      // Update currentSong immediately for UI responsiveness
      state = state.copyWith(
        currentSong: song,
        isPlaying: false, // Will be updated when audio actually starts
        playContext: context,
        contextId: contextId,
      );
      print('DEBUG: Current song updated in state immediately');

      // Update the queue if a playlist is provided
      if (playlist != null) {
        state = state.copyWith(queue: playlist);
        print('DEBUG: Queue updated with ${playlist.length} songs');
        print('DEBUG: Queue order:');
        for (int i = 0; i < playlist.length; i++) {
          print('  Queue[$i]: ${playlist[i].title} (ID: ${playlist[i].id})');
        }
      }

      // Skip audio handler for now and use direct fallback
      print('DEBUG: Using direct fallback player...');
      await _playWithFallback(song);
    } catch (error, stack) {
      print('ERROR in playSong: $error');
      print('Stack trace: $stack');
    }
  }

  Future<void> _playWithFallback(Song song) async {
    try {
      print('DEBUG: AudioService playing: ${song.title}');

      // Show simple status bar notification
      await _notificationService.showNowPlayingNotification(song);
      print(
        'DEBUG: Status bar notification shown for: ${song.title} by ${song.artist}',
      );

      // Create MediaItem for AudioHandler (if available) as backup
      if (_audioHandler != null) {
        print(
          'DEBUG: AudioHandler is available, creating MediaItem as backup...',
        );
        final mediaItem = audio_svc.MediaItem(
          id: song.id.toString(),
          album: song.album,
          title: song.title,
          artist: song.artist,
          duration: const Duration(
            minutes: 3,
          ), // Default duration, will be updated when known
          artUri: Uri.tryParse(''), // No album art for now
          extras: {'id': song.id, 'uri': song.uri},
        );

        // Set media item for status bar
        _audioHandler!.mediaItem.add(mediaItem);

        // Set audio source in handler for proper playback control
        await _audioHandler!.setAudioSource([mediaItem]);

        print('DEBUG: MediaItem created and set for AudioHandler as backup');
        print(
          'DEBUG: MediaItem details - Title: ${mediaItem.title}, Artist: ${mediaItem.artist}',
        );
      } else {
        print(
          'DEBUG: AudioHandler is NULL - using simple notification instead',
        );
      }

      // Use AudioService to play
      final success = await _audioService.playSong(song);

      if (success) {
        // Add to recently played
        final repository = _ref.read(audioRepositoryProvider);
        await repository.addToRecentlyPlayed(song.id);
        await repository.incrementPlayCount(song.id);

        // Only update isPlaying, currentSong is already set
        state = state.copyWith(isPlaying: true);

        print('DEBUG: Audio playback started successfully');
      } else {
        print('DEBUG: Audio playback failed');
      }
    } catch (e) {
      print('DEBUG: Audio player failed: $e');

      // Basic fallback - just update playing state
      state = state.copyWith(isPlaying: true);
    }
  }

  Future<void> _playSongWithoutQueueUpdate(Song song) async {
    try {
      print(
        'DEBUG: _playSongWithoutQueueUpdate called with: ${song.title} (ID: ${song.id})',
      );

      // Update currentSong immediately for UI responsiveness
      // PENTING: Jangan update queue di sini, biarkan queue tetap sama
      state = state.copyWith(
        currentSong: song,
        isPlaying: false, // Will be updated when audio actually starts
        // Jangan update queue, playContext, atau contextId
      );
      print(
        'DEBUG: Current song updated in state (queue preserved): ${song.title}',
      );

      // Update notification for the new song
      await _notificationService.updateNowPlayingNotification(song);
      print(
        'DEBUG: Notification updated for next/previous song: ${song.title}',
      );

      // Play the song without updating queue
      await _playWithFallback(song);
    } catch (error, stack) {
      print('ERROR in _playSongWithoutQueueUpdate: $error');
      print('Stack trace: $stack');
    }
  }

  Future<void> play() async {
    try {
      if (state.currentSong != null) {
        // Use AudioHandler if available for system notifications
        if (_audioHandler != null) {
          await _audioHandler!.play();
        } else {
          await _audioService.play();
        }
        state = state.copyWith(isPlaying: true);
        print('DEBUG: Play command executed - state updated to playing');
      } else {
        print('DEBUG: No song to play');
      }
    } catch (e) {
      print('DEBUG: Play failed: $e');
    }
  }

  Future<void> pause() async {
    try {
      // Use AudioHandler if available for system notifications
      if (_audioHandler != null) {
        await _audioHandler!.pause();
      } else {
        await _audioService.pause();
      }

      // Hide the notification when paused
      await _notificationService.hideNowPlayingNotification();

      state = state.copyWith(isPlaying: false);
      print('DEBUG: Pause command executed - state updated to paused');
    } catch (e) {
      print('DEBUG: Pause failed: $e');
    }
  }

  Future<void> seekToNext() async {
    try {
      await _playNextSong();
    } catch (e) {
      print('DEBUG: Next song failed: $e');
    }
  }

  Future<void> _handleSongCompleted() async {
    print('DEBUG: Song completed, checking if auto-next should proceed...');

    // Pastikan ada lagu yang sedang diputar dan bukan karena error
    if (state.currentSong == null) {
      print('DEBUG: No current song, skipping auto-next');
      return;
    }

    // Cek apakah lagu benar-benar sudah diputar minimal beberapa detik
    if (state.position.inSeconds < 3) {
      print(
        'DEBUG: Song completed too quickly (${state.position.inSeconds}s), might be error - skipping auto-next',
      );
      return;
    }

    print(
      'DEBUG: Song ${state.currentSong!.title} completed after ${state.position.inSeconds}s, proceeding with auto-next',
    );

    if (state.repeatMode == RepeatMode.one) {
      // Repeat current song
      if (state.currentSong != null) {
        print('DEBUG: Repeat mode ONE, replaying current song');
        await _playSongWithoutQueueUpdate(state.currentSong!);
      }
      return;
    }

    await _playNextSong();
  }

  Future<void> _playNextSong() async {
    try {
      List<Song> songsToUse = [];

      print(
        'DEBUG: _playNextSong - Current context: ${state.playContext}, contextId: ${state.contextId}',
      );
      print('DEBUG: _playNextSong - Current queue size: ${state.queue.length}');

      // Prioritaskan state.queue yang sudah ada, karena sudah dalam urutan yang benar
      if (state.queue.isNotEmpty) {
        songsToUse = state.queue;
        print('DEBUG: Using existing queue with ${songsToUse.length} songs');
        print('DEBUG: Queue contents:');
        for (int i = 0; i < songsToUse.length; i++) {
          print(
            '  Queue[$i]: ${songsToUse[i].title} (ID: ${songsToUse[i].id})',
          );
        }
      } else {
        print('DEBUG: Queue empty, building from context...');
        // Fallback: ambil berdasarkan konteks jika queue kosong
        switch (state.playContext) {
          case PlayContext.playlist:
            if (state.contextId != null) {
              // Get songs from specific playlist
              final playlists = await _ref.read(playlistsProvider.future);
              final allSongs = await _ref.read(songsProvider.future);
              final playlist = playlists.firstWhere(
                (p) => p.id == state.contextId,
                orElse: () => Playlist(
                  id: '',
                  name: '',
                  songIds: [],
                  createdAt: DateTime.now(),
                ),
              );
              print(
                'DEBUG: Found playlist: ${playlist.name} with ${playlist.songIds.length} songIds',
              );
              print('DEBUG: Playlist songIds: ${playlist.songIds}');

              // Pastikan urutan songs sesuai dengan urutan songIds
              songsToUse = [];
              for (int songId in playlist.songIds) {
                final song = allSongs.firstWhere(
                  (s) => s.id == songId,
                  orElse: () =>
                      Song(id: 0, title: '', artist: '', album: '', uri: ''),
                );
                if (song.id != 0) {
                  songsToUse.add(song);
                  print(
                    'DEBUG: Added song to playlist: ${song.title} (ID: ${song.id})',
                  );
                } else {
                  print('DEBUG: Song with ID $songId not found in allSongs');
                }
              }
              print(
                'DEBUG: Built playlist songs in correct order: ${songsToUse.length} songs',
              );
            }
            break;
          case PlayContext.favorites:
            // Get favorite songs
            final allSongs = await _ref.read(songsProvider.future);
            final favoriteIds = await _ref.read(favoritesProvider.future);
            songsToUse = allSongs
                .where((song) => favoriteIds.contains(song.id))
                .toList();
            print('DEBUG: Built favorites songs: ${songsToUse.length} songs');
            break;
          case PlayContext.songs:
          default:
            // Use all songs
            songsToUse = await _ref.read(songsProvider.future);
            print('DEBUG: Built all songs: ${songsToUse.length} songs');
            break;
        }
      }

      if (state.currentSong != null && songsToUse.isNotEmpty) {
        final currentSongId = state.currentSong!.id;
        final currentIndex = songsToUse.indexWhere(
          (song) => song.id == currentSongId,
        );

        print(
          'DEBUG: Current song: ${state.currentSong!.title} (ID: $currentSongId)',
        );
        print(
          'DEBUG: Found at index: $currentIndex, Total songs: ${songsToUse.length}',
        );

        // Debug: Print surrounding songs for context
        if (currentIndex >= 0 && currentIndex < songsToUse.length) {
          print(
            'DEBUG: Song at current index [$currentIndex]: ${songsToUse[currentIndex].title} (ID: ${songsToUse[currentIndex].id})',
          );

          if (currentIndex > 0) {
            print(
              'DEBUG: Previous song [${currentIndex - 1}]: ${songsToUse[currentIndex - 1].title} (ID: ${songsToUse[currentIndex - 1].id})',
            );
          }

          if (currentIndex + 1 < songsToUse.length) {
            print(
              'DEBUG: Next song [${currentIndex + 1}]: ${songsToUse[currentIndex + 1].title} (ID: ${songsToUse[currentIndex + 1].id})',
            );
          }
        }

        // Pastikan currentIndex valid dan ada lagu berikutnya
        if (currentIndex >= 0 && currentIndex + 1 < songsToUse.length) {
          final nextIndex = currentIndex + 1;
          final nextSong = songsToUse[nextIndex];
          print(
            'DEBUG: Will play next song at index $nextIndex: ${nextSong.title} (ID: ${nextSong.id})',
          );
          await _playSongWithoutQueueUpdate(nextSong);
          print(
            'DEBUG: Successfully started playing next song: ${nextSong.title} from ${state.playContext}',
          );
        } else if (state.repeatMode == RepeatMode.all &&
            songsToUse.isNotEmpty) {
          // Loop back to first song if repeat all is enabled
          final firstSong = songsToUse.first;
          print(
            'DEBUG: End reached, looping back to first song: ${firstSong.title} (ID: ${firstSong.id})',
          );
          await _playSongWithoutQueueUpdate(firstSong);
          print(
            'DEBUG: Successfully looped back to first song in ${state.playContext}',
          );
        } else {
          print(
            'DEBUG: End of ${state.playContext} reached - currentIndex: $currentIndex, length: ${songsToUse.length}',
          );
          // Stop playback at the end
          state = state.copyWith(isPlaying: false);
          print('DEBUG: Playback stopped at end of queue');
        }
      } else {
        print(
          'DEBUG: Cannot play next - currentSong: ${state.currentSong?.title}, songsToUse.length: ${songsToUse.length}',
        );
        if (state.currentSong != null) {
          print('DEBUG: Current song ID: ${state.currentSong!.id}');
          print(
            'DEBUG: Available song IDs: ${songsToUse.map((s) => s.id).toList()}',
          );
        }
      }
    } catch (e) {
      print('DEBUG: Play next song failed: $e');
    }
  }

  Future<void> seekToPrevious() async {
    try {
      List<Song> songsToUse = [];

      // Prioritaskan state.queue yang sudah ada, karena sudah dalam urutan yang benar
      if (state.queue.isNotEmpty) {
        songsToUse = state.queue;
        print(
          'DEBUG: Using existing queue for previous with ${songsToUse.length} songs',
        );
      } else {
        // Fallback: ambil berdasarkan konteks jika queue kosong
        switch (state.playContext) {
          case PlayContext.playlist:
            if (state.contextId != null) {
              // Get songs from specific playlist
              final playlists = await _ref.read(playlistsProvider.future);
              final allSongs = await _ref.read(songsProvider.future);
              final playlist = playlists.firstWhere(
                (p) => p.id == state.contextId,
                orElse: () => Playlist(
                  id: '',
                  name: '',
                  songIds: [],
                  createdAt: DateTime.now(),
                ),
              );
              // Pastikan urutan songs sesuai dengan urutan songIds
              songsToUse = [];
              for (int songId in playlist.songIds) {
                final song = allSongs.firstWhere(
                  (s) => s.id == songId,
                  orElse: () =>
                      Song(id: 0, title: '', artist: '', album: '', uri: ''),
                );
                if (song.id != 0) {
                  songsToUse.add(song);
                }
              }
            }
            break;
          case PlayContext.favorites:
            // Get favorite songs
            final allSongs = await _ref.read(songsProvider.future);
            final favoriteIds = await _ref.read(favoritesProvider.future);
            songsToUse = allSongs
                .where((song) => favoriteIds.contains(song.id))
                .toList();
            break;
          case PlayContext.songs:
          default:
            // Use all songs
            songsToUse = await _ref.read(songsProvider.future);
            break;
        }
      }

      if (state.currentSong != null && songsToUse.isNotEmpty) {
        final currentSongId = state.currentSong!.id;
        final currentIndex = songsToUse.indexWhere(
          (song) => song.id == currentSongId,
        );

        print(
          'DEBUG: Previous - Current song: ${state.currentSong!.title} (ID: $currentSongId)',
        );
        print(
          'DEBUG: Previous - Found at index: $currentIndex, Total songs: ${songsToUse.length}',
        );

        // Debug: Print surrounding songs for context
        if (currentIndex >= 0 && currentIndex < songsToUse.length) {
          print(
            'DEBUG: Previous - Song at current index [$currentIndex]: ${songsToUse[currentIndex].title} (ID: ${songsToUse[currentIndex].id})',
          );

          if (currentIndex > 0) {
            print(
              'DEBUG: Previous - Will go to previous song [${currentIndex - 1}]: ${songsToUse[currentIndex - 1].title} (ID: ${songsToUse[currentIndex - 1].id})',
            );
          }
        }

        if (currentIndex > 0) {
          final previousIndex = currentIndex - 1;
          final previousSong = songsToUse[previousIndex];
          await _playSongWithoutQueueUpdate(previousSong);
          print(
            'DEBUG: Playing previous song: ${previousSong.title} from ${state.playContext} (index $previousIndex)',
          );
        } else if (state.repeatMode == RepeatMode.all &&
            songsToUse.isNotEmpty) {
          // Loop to last song if repeat all is enabled
          final lastSong = songsToUse.last;
          await _playSongWithoutQueueUpdate(lastSong);
          print(
            'DEBUG: Looping to last song in ${state.playContext}: ${lastSong.title}',
          );
        } else {
          print(
            'DEBUG: Beginning of ${state.playContext} reached - currentIndex: $currentIndex',
          );
        }
      }
    } catch (e) {
      print('DEBUG: Previous song failed: $e');
    }
  }

  Future<void> seek(Duration position) async {
    try {
      // Use AudioHandler if available for system notifications
      if (_audioHandler != null) {
        await _audioHandler!.seek(position);
      } else {
        await _audioService.seek(position);
      }
      print('DEBUG: Seek to $position');
    } catch (e) {
      print('DEBUG: Seek failed: $e');
    }
  }

  void toggleShuffle() {
    final newShuffleMode = !state.isShuffling;
    state = state.copyWith(isShuffling: newShuffleMode);
    print('DEBUG: Shuffle toggled to: $newShuffleMode');

    // Optionally shuffle the current queue
    if (newShuffleMode && state.queue.isNotEmpty) {
      final shuffledQueue = List<Song>.from(state.queue);
      shuffledQueue.shuffle();
      state = state.copyWith(queue: shuffledQueue);
      print('DEBUG: Queue shuffled');
    }
  }

  void toggleRepeat() {
    RepeatMode newRepeatMode;

    switch (state.repeatMode) {
      case RepeatMode.none:
        newRepeatMode = RepeatMode.all;
        break;
      case RepeatMode.all:
        newRepeatMode = RepeatMode.one;
        break;
      case RepeatMode.one:
        newRepeatMode = RepeatMode.none;
        break;
    }

    state = state.copyWith(repeatMode: newRepeatMode);
    print('DEBUG: Repeat mode changed to: $newRepeatMode');
  }
}
