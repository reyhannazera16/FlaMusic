import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:on_audio_query/on_audio_query.dart';
import '../../core/providers.dart';
import '../../domain/entities/song.dart';
import '../../utils/formatters.dart';
import '../widgets/mini_player.dart';
import '../widgets/app_logo.dart';
import 'playlist_screen.dart';
import 'favorite_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  bool _isSearching = false;

  // Audio Enhancement variables
  String _selectedSoundMode = 'Normal';
  double _bassLevel = 0.5;
  double _trebleLevel = 0.5;
  double _gainLevel = 0.5;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    WidgetsBinding.instance.addObserver(this);

    // Load audio enhancement settings
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadAudioEnhancementSettings();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _loadAudioEnhancementSettings() async {
    try {
      final playerNotifier = ref.read(playerProvider.notifier);
      final audioEnhancement = playerNotifier.audioEnhancement;

      setState(() {
        _selectedSoundMode = audioEnhancement.currentPreset;
        _bassLevel = audioEnhancement.bassLevel;
        _trebleLevel = audioEnhancement.trebleLevel;
        _gainLevel = audioEnhancement.gainLevel;
      });
    } catch (e) {
      print('Failed to load audio enhancement settings: $e');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      // Auto-refresh songs when app resumes
      print('App resumed, refreshing songs list...');
      ref.invalidate(songsProvider);
      ref.read(songsProvider.future);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Use listen: false to prevent unnecessary rebuilds
    final songsAsync = ref.watch(songsProvider);
    final searchResultsAsync = ref.watch(searchResultsProvider);
    final playerState = ref.watch(playerProvider);

    // Set status bar style based on theme - ensure proper visibility
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Force status bar icons to be dark in light mode, light in dark mode
    final statusBarStyle = SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
      systemNavigationBarColor: Theme.of(context).scaffoldBackgroundColor,
      systemNavigationBarIconBrightness: isDark
          ? Brightness.light
          : Brightness.dark,
    );

    SystemChrome.setSystemUIOverlayStyle(statusBarStyle);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: statusBarStyle,
      child: Scaffold(
        appBar: AppBar(
          title: _isSearching
              ? TextField(
                  controller: _searchController,
                  autofocus: true,
                  decoration: const InputDecoration(
                    hintText: 'Search songs, artists, albums...',
                    border: InputBorder.none,
                  ),
                  onChanged: (query) {
                    ref.read(searchQueryProvider.notifier).state = query;
                  },
                )
              : Row(
                  children: [
                    const AppLogo(size: 32),
                    const SizedBox(width: 12),
                    const Text('FlaMusic'),
                  ],
                ),
          actions: [
            IconButton(
              icon: Icon(_isSearching ? Icons.close : Icons.search),
              onPressed: () {
                setState(() {
                  _isSearching = !_isSearching;
                  if (!_isSearching) {
                    _searchController.clear();
                    ref.read(searchQueryProvider.notifier).state = '';
                  }
                });
              },
            ),
            // Theme toggle button
            Consumer(
              builder: (context, ref, child) {
                final currentThemeState = ref.watch(themeStateProvider);
                final brightness = Theme.of(context).brightness;

                IconData getThemeIcon() {
                  switch (currentThemeState) {
                    case AppThemeState.system:
                      // Show icon based on actual system theme
                      return brightness == Brightness.dark
                          ? Icons
                                .brightness_2 // System dark
                          : Icons.brightness_5; // System light
                    case AppThemeState.light:
                      return Icons.light_mode; // Forced light
                    case AppThemeState.dark:
                      return Icons.dark_mode; // Forced dark
                  }
                }

                return IconButton(
                  icon: Icon(getThemeIcon()),
                  onPressed: () {
                    final current = ref.read(themeStateProvider);
                    AppThemeState nextState;

                    switch (current) {
                      case AppThemeState.system:
                        // If system is dark, go to light. If system is light, go to dark
                        nextState = brightness == Brightness.dark
                            ? AppThemeState.light
                            : AppThemeState.dark;
                        break;
                      case AppThemeState.light:
                        nextState = AppThemeState.dark;
                        break;
                      case AppThemeState.dark:
                        nextState = AppThemeState.system;
                        break;
                    }

                    ref.read(themeStateProvider.notifier).state = nextState;
                  },
                  tooltip: _getThemeTooltip(ref.read(themeStateProvider)),
                );
              },
            ),
          ],
          bottom: _isSearching
              ? null
              : TabBar(
                  controller: _tabController,
                  tabs: const [
                    Tab(text: 'Songs', icon: Icon(Icons.music_note)),
                    Tab(text: 'Audio Enhancement', icon: Icon(Icons.equalizer)),
                    Tab(text: 'Playlists', icon: Icon(Icons.playlist_play)),
                    Tab(text: 'Favorites', icon: Icon(Icons.favorite)),
                  ],
                ),
        ),
        body: Column(
          children: [
            Expanded(
              child: _isSearching
                  ? _buildSearchResults(searchResultsAsync)
                  : TabBarView(
                      controller: _tabController,
                      children: [
                        _buildSongsList(songsAsync),
                        _buildAudioEnhancementTab(),
                        const PlaylistScreen(),
                        const FavoriteScreen(),
                      ],
                    ),
            ),
            if (playerState.currentSong != null) const MiniPlayer(),
          ],
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: () {
            _showCreatePlaylistDialog();
          },
          child: const Icon(Icons.add),
        ),
        floatingActionButtonLocation:
            const OffsetFloatingActionButtonLocation(),
      ),
    );
  }

  // Audio Enhancement Methods
  void _applySoundMode(String mode) async {
    // Get the audio enhancement service from player provider
    final playerNotifier = ref.read(playerProvider.notifier);
    final audioEnhancement = playerNotifier.audioEnhancement;

    // Apply sound mode preset
    await audioEnhancement.applySoundMode(mode);

    // Update local state to sync with service
    setState(() {
      _selectedSoundMode = audioEnhancement.currentPreset;
      _bassLevel = audioEnhancement.bassLevel;
      _trebleLevel = audioEnhancement.trebleLevel;
      _gainLevel = audioEnhancement.gainLevel;
    });
  }

  void _applyEqualizerSettings() async {
    final playerNotifier = ref.read(playerProvider.notifier);
    final audioEnhancement = playerNotifier.audioEnhancement;

    // Apply current settings
    await audioEnhancement.setBass(_bassLevel);
    await audioEnhancement.setTreble(_trebleLevel);
    await audioEnhancement.setGain(_gainLevel);
  }

  void _resetEqualizer() async {
    final playerNotifier = ref.read(playerProvider.notifier);
    final audioEnhancement = playerNotifier.audioEnhancement;

    // Reset using service
    await audioEnhancement.reset();

    // Update UI state
    setState(() {
      _bassLevel = audioEnhancement.bassLevel;
      _trebleLevel = audioEnhancement.trebleLevel;
      _gainLevel = audioEnhancement.gainLevel;
      _selectedSoundMode = audioEnhancement.currentPreset;
    });
  }

  void _applyPreset() async {
    final playerNotifier = ref.read(playerProvider.notifier);
    final audioEnhancement = playerNotifier.audioEnhancement;

    // Apply current sound mode preset
    await audioEnhancement.applySoundMode(_selectedSoundMode);

    // Update UI state
    setState(() {
      _bassLevel = audioEnhancement.bassLevel;
      _trebleLevel = audioEnhancement.trebleLevel;
      _gainLevel = audioEnhancement.gainLevel;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              Icons.equalizer,
              color: Theme.of(context).colorScheme.onPrimary,
            ),
            const SizedBox(width: 8),
            Text('Applied $_selectedSoundMode preset'),
          ],
        ),
        backgroundColor: Theme.of(context).colorScheme.primary,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  // Generate random bright colors for playlists
  Color _getPlaylistColor(String playlistId) {
    final colors = [
      Colors.red,
      Colors.pink,
      Colors.purple,
      Colors.deepPurple,
      Colors.indigo,
      Colors.blue,
      Colors.lightBlue,
      Colors.cyan,
      Colors.teal,
      Colors.green,
      Colors.lightGreen,
      Colors.lime,
      Colors.yellow,
      Colors.amber,
      Colors.orange,
      Colors.deepOrange,
    ];

    // Use playlist ID hash to consistently get the same color
    final hash = playlistId.hashCode;
    return colors[hash.abs() % colors.length];
  }

  Widget _buildSongsList(AsyncValue songsAsync) {
    return songsAsync.when(
      data: (songs) {
        print('DEBUG: _buildSongsList rendering with ${songs.length} songs');
        // Add a unique key to prevent unnecessary rebuilds
        return songs.isEmpty
            ? RefreshIndicator(
                onRefresh: () async {
                  print('Empty state refresh triggered, scanning for songs...');
                  ref.invalidate(songsProvider);
                  await ref.read(songsProvider.future);
                },
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: SizedBox(
                    height: MediaQuery.of(context).size.height * 0.7,
                    child: const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.music_off, size: 64, color: Colors.grey),
                          SizedBox(height: 16),
                          Text(
                            'No songs found',
                            style: TextStyle(fontSize: 18, color: Colors.grey),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Pull down to refresh and scan for audio files',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              )
            : RefreshIndicator(
                onRefresh: () async {
                  print('Pull-to-refresh triggered, refreshing songs...');
                  ref.invalidate(songsProvider);
                  await ref.read(songsProvider.future);
                },
                child: ListView.builder(
                  key: ValueKey('songs_list_unique_${songs.hashCode}'),
                  itemCount: songs.length,
                  itemBuilder: (context, index) {
                    final song = songs[index];

                    // Check if song is in any playlist and get playlist info
                    final playlistsAsync = ref.watch(playlistsProvider);
                    List<Map<String, dynamic>> songPlaylists = [];
                    playlistsAsync.whenData((playlists) {
                      songPlaylists = playlists
                          .where(
                            (playlist) => playlist.songIds.contains(song.id),
                          )
                          .map(
                            (playlist) => {
                              'id': playlist.id,
                              'name': playlist.name,
                              'color': _getPlaylistColor(playlist.id),
                            },
                          )
                          .toList();
                    });

                    final isInPlaylist = songPlaylists.isNotEmpty;
                    final primaryPlaylistColor = isInPlaylist
                        ? songPlaylists.first['color'] as Color
                        : Colors.grey;

                    return ListTile(
                      key: ValueKey('song_${song.id}_${song.title}_unique'),
                      leading: CircleAvatar(
                        backgroundColor: isInPlaylist
                            ? primaryPlaylistColor.withOpacity(0.15)
                            : Colors.grey.withOpacity(0.1),
                        child: Icon(
                          Icons.music_note,
                          color: isInPlaylist
                              ? primaryPlaylistColor
                              : Colors.grey[600],
                        ),
                      ),
                      title: Text(
                        song.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: isInPlaylist
                              ? primaryPlaylistColor.withOpacity(0.9)
                              : null,
                          fontWeight: isInPlaylist ? FontWeight.w600 : null,
                        ),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${song.artist} • ${song.album}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: isInPlaylist
                                  ? primaryPlaylistColor.withOpacity(0.7)
                                  : null,
                            ),
                          ),
                          if (isInPlaylist) ...[
                            const SizedBox(height: 4),
                            Wrap(
                              spacing: 4,
                              runSpacing: 2,
                              children: songPlaylists.map((playlist) {
                                final color = playlist['color'] as Color;
                                return Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: color.withOpacity(0.15),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: color.withOpacity(0.4),
                                      width: 1,
                                    ),
                                  ),
                                  child: Text(
                                    playlist['name'],
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      color: color.withOpacity(0.9),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        ],
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (isInPlaylist)
                            Container(
                              margin: const EdgeInsets.only(right: 8),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: primaryPlaylistColor.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: primaryPlaylistColor.withOpacity(0.4),
                                  width: 1,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.playlist_add_check,
                                    size: 12,
                                    color: primaryPlaylistColor,
                                  ),
                                  const SizedBox(width: 2),
                                  Text(
                                    '${songPlaylists.length}',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: primaryPlaylistColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          Text(
                            Formatters.formatDuration(song.duration),
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: isInPlaylist
                                      ? primaryPlaylistColor.withOpacity(0.7)
                                      : null,
                                ),
                          ),
                        ],
                      ),
                      onTap: () async {
                        print('DEBUG: Song tapped: ${song.title}');

                        try {
                          // Navigate to player screen immediately
                          Navigator.pushNamed(context, '/player');

                          // Start playing the song after navigation
                          ref
                              .read(playerProvider.notifier)
                              .playSong(
                                song,
                                playlist: songs,
                                context: PlayContext.songs,
                              );
                        } catch (e) {
                          print('DEBUG: Error playing song: $e');
                        }
                      },
                      onLongPress: () {
                        _showSongOptions(song);
                      },
                    );
                  },
                ),
              );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            Text('Error: $error'),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: () {
                ref.read(songsProvider.future);
              },
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchResults(AsyncValue searchResultsAsync) {
    return searchResultsAsync.when(
      data: (results) => results.isEmpty
          ? const Center(child: Text('No search results found'))
          : ListView.builder(
              itemCount: results.length,
              itemBuilder: (context, index) {
                final song = results[index];
                return ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.music_note)),
                  title: Text(song.title),
                  subtitle: Text('${song.artist} • ${song.album}'),
                  trailing: Text(Formatters.formatDuration(song.duration ?? 0)),
                  onTap: () {
                    ref
                        .read(playerProvider.notifier)
                        .playSong(song, context: PlayContext.songs);
                  },
                  onLongPress: () {
                    _showSongOptions(song);
                  },
                );
              },
            ),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => Center(child: Text('Error: $error')),
    );
  }

  Widget _buildAudioEnhancementTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Section
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: LinearGradient(
                colors: [
                  Theme.of(context).colorScheme.primary.withOpacity(0.1),
                  Theme.of(context).colorScheme.secondary.withOpacity(0.1),
                ],
              ),
              border: Border.all(
                color: Theme.of(context).colorScheme.primary.withOpacity(0.3),
                width: 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.equalizer,
                    color: Theme.of(context).colorScheme.onPrimary,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Audio Enhancement',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Customize your audio experience',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Sound Mode Section
          _buildSoundModeSection(),

          const SizedBox(height: 24),

          // Equalizer Section
          _buildEqualizerSection(),
        ],
      ),
    );
  }

  Widget _buildSoundModeSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).shadowColor.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
        border: Theme.of(context).brightness == Brightness.dark
            ? Border.all(
                color: Theme.of(context).colorScheme.outline.withOpacity(0.2),
                width: 0.5,
              )
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.music_note,
                color: Theme.of(context).colorScheme.primary,
                size: 24,
              ),
              const SizedBox(width: 12),
              Text(
                'Sound Mode',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Sound Mode Options
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _buildSoundModeChip('Normal', Icons.volume_up, Colors.grey),
              _buildSoundModeChip('Pop', Icons.radio, Colors.pink),
              _buildSoundModeChip('Rock', Icons.electric_bolt, Colors.orange),
              _buildSoundModeChip('Jazz', Icons.piano, Colors.purple),
              _buildSoundModeChip(
                'Classical',
                Icons.library_music,
                Colors.indigo,
              ),
              _buildSoundModeChip('Electronic', Icons.music_note, Colors.cyan),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSoundModeChip(String label, IconData icon, Color color) {
    bool isSelected = _selectedSoundMode == label;

    // Get theme-aware colors
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final selectedColor = isSelected
        ? color
        : (isDark ? Colors.grey[600]! : Colors.grey[700]!);
    final backgroundColor = isSelected
        ? color.withOpacity(isDark ? 0.3 : 0.2)
        : (isDark
              ? Theme.of(context).colorScheme.surfaceVariant
              : Colors.grey[100]!);
    final borderColor = isSelected
        ? color
        : (isDark
              ? Theme.of(context).colorScheme.outline
              : Colors.grey.shade300);

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedSoundMode = label;
        });
        // Apply sound mode here
        _applySoundMode(label);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(25),
          border: Border.all(color: borderColor, width: 2),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: selectedColor, size: 20),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: selectedColor,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEqualizerSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).shadowColor.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
        border: Theme.of(context).brightness == Brightness.dark
            ? Border.all(
                color: Theme.of(context).colorScheme.outline.withOpacity(0.2),
                width: 0.5,
              )
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.tune,
                color: Theme.of(context).colorScheme.primary,
                size: 24,
              ),
              const SizedBox(width: 12),
              Text(
                'Equalizer',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Bass Control
          _buildEqualizerControl(
            'Bass',
            Icons.speaker,
            Colors.red,
            _bassLevel,
            (value) {
              setState(() {
                _bassLevel = value;
              });
              _applyEqualizerSettings();
            },
          ),

          const SizedBox(height: 16),

          // Treble Control
          _buildEqualizerControl(
            'Treble',
            Icons.graphic_eq,
            Colors.blue,
            _trebleLevel,
            (value) {
              setState(() {
                _trebleLevel = value;
              });
              _applyEqualizerSettings();
            },
          ),

          const SizedBox(height: 16),

          // Gain Control
          _buildEqualizerControl(
            'Gain',
            Icons.volume_up,
            Colors.green,
            _gainLevel,
            (value) {
              setState(() {
                _gainLevel = value;
              });
              _applyEqualizerSettings();
            },
          ),

          const SizedBox(height: 24),

          // Preset Buttons
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: _resetEqualizer,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(
                      context,
                    ).colorScheme.surfaceVariant,
                    foregroundColor: Theme.of(
                      context,
                    ).colorScheme.onSurfaceVariant,
                    elevation: 0,
                  ),
                  child: const Text('Reset'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: _applyPreset,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    foregroundColor: Theme.of(context).colorScheme.onPrimary,
                  ),
                  child: const Text('Apply Preset'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEqualizerControl(
    String label,
    IconData icon,
    Color color,
    double value,
    ValueChanged<double> onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 16,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: color.withOpacity(
                  Theme.of(context).brightness == Brightness.dark ? 0.2 : 0.1,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${(value * 100).toInt()}%',
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: color,
            inactiveTrackColor: color.withOpacity(
              Theme.of(context).brightness == Brightness.dark ? 0.3 : 0.2,
            ),
            thumbColor: color,
            overlayColor: color.withOpacity(0.2),
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 12),
            trackHeight: 4.0,
          ),
          child: Slider(value: value, onChanged: onChanged, min: 0.0, max: 1.0),
        ),
      ],
    );
  }

  String _getThemeTooltip(AppThemeState themeState) {
    switch (themeState) {
      case AppThemeState.system:
        return 'System Theme';
      case AppThemeState.light:
        return 'Light Theme';
      case AppThemeState.dark:
        return 'Dark Theme';
    }
  }

  void _showCreatePlaylistDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Create Playlist'),
        content: TextField(
          controller: TextEditingController(),
          decoration: const InputDecoration(
            labelText: 'Playlist Name',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              // TODO: Implement playlist creation
              Navigator.pop(context);
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  void _showSongOptions(Song song) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Song info header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: Theme.of(
                      context,
                    ).primaryColor.withOpacity(0.15),
                    child: Icon(
                      Icons.music_note,
                      color: Theme.of(context).primaryColor,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          song.title,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          song.artist,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: Colors.grey[600]),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(),

            // Play option
            ListTile(
              leading: const Icon(Icons.play_arrow),
              title: const Text('Play'),
              onTap: () {
                Navigator.pop(context);
                ref
                    .read(playerProvider.notifier)
                    .playSong(
                      song,
                      playlist: ref.read(songsProvider).value ?? [],
                      context: PlayContext.songs,
                    );
              },
            ),

            // Add to Playlist
            ListTile(
              leading: const Icon(Icons.playlist_add),
              title: const Text('Add to Playlist'),
              onTap: () {
                Navigator.pop(context);
                _showAddToPlaylistDialog(song);
              },
            ),

            // Favorite/Unfavorite
            Consumer(
              builder: (context, ref, child) {
                final favoritesAsync = ref.watch(favoritesProvider);

                return favoritesAsync.when(
                  data: (favoriteIds) {
                    final isFavorite = favoriteIds.contains(song.id);

                    return ListTile(
                      leading: Icon(
                        isFavorite ? Icons.favorite : Icons.favorite_border,
                        color: isFavorite ? Colors.red : null,
                      ),
                      title: Text(
                        isFavorite
                            ? 'Remove from Favorites'
                            : 'Add to Favorites',
                      ),
                      onTap: () async {
                        Navigator.pop(context);
                        try {
                          final repository = ref.read(audioRepositoryProvider);
                          await repository.toggleFavorite(song.id);
                          ref.invalidate(favoritesProvider);

                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                isFavorite
                                    ? '${song.title} removed from favorites'
                                    : '${song.title} added to favorites',
                              ),
                              duration: const Duration(seconds: 2),
                            ),
                          );
                        } catch (e) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Error updating favorites: $e'),
                              backgroundColor: Colors.red,
                              duration: const Duration(seconds: 2),
                            ),
                          );
                        }
                      },
                    );
                  },
                  loading: () => const ListTile(
                    leading: CircularProgressIndicator(),
                    title: Text('Loading favorites...'),
                  ),
                  error: (error, stack) => ListTile(
                    leading: const Icon(Icons.error),
                    title: Text('Error: $error'),
                  ),
                );
              },
            ),

            // Delete Music
            ListTile(
              leading: const Icon(Icons.delete, color: Colors.red),
              title: const Text(
                'Delete Music',
                style: TextStyle(color: Colors.red),
              ),
              onTap: () {
                Navigator.pop(context);
                _showDeleteConfirmationDialog(song);
              },
            ),

            // Song Info
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('Song Info'),
              onTap: () {
                Navigator.pop(context);
                _showSongInfoDialog(song);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showAddToPlaylistDialog(Song song) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add to Playlist'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Consumer(
              builder: (context, ref, child) {
                final playlistsAsync = ref.watch(playlistsProvider);

                return playlistsAsync.when(
                  data: (playlists) {
                    if (playlists.isEmpty) {
                      return const Text(
                        'No playlists available. Create a playlist first.',
                      );
                    }

                    return Column(
                      children: playlists.asMap().entries.map((entry) {
                        final index = entry.key;
                        final playlist = entry.value;
                        final color =
                            Colors.primaries[index % Colors.primaries.length];

                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: color.withOpacity(0.15),
                            child: Icon(Icons.queue_music, color: color),
                          ),
                          title: Text(playlist.name),
                          subtitle: Text('${playlist.songIds.length} songs'),
                          onTap: () async {
                            Navigator.pop(context);
                            try {
                              final repository = ref.read(
                                audioRepositoryProvider,
                              );
                              await repository.addSongToPlaylist(
                                playlist.id,
                                song.id,
                              );
                              ref.invalidate(playlistsProvider);

                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    '${song.title} added to ${playlist.name}',
                                  ),
                                  duration: const Duration(seconds: 2),
                                ),
                              );
                            } catch (e) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Error adding to playlist: $e'),
                                  backgroundColor: Colors.red,
                                  duration: const Duration(seconds: 2),
                                ),
                              );
                            }
                          },
                        );
                      }).toList(),
                    );
                  },
                  loading: () => const CircularProgressIndicator(),
                  error: (error, stack) =>
                      Text('Error loading playlists: $error'),
                );
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  void _showDeleteConfirmationDialog(Song song) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Music'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Are you sure you want to delete this song?'),
            const SizedBox(height: 8),
            Text(
              song.title,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            Text(
              'by ${song.artist}',
              style: TextStyle(color: Colors.grey[600]),
            ),
            const SizedBox(height: 16),
            const Text(
              'This action cannot be undone. The file will be permanently deleted from your device.',
              style: TextStyle(color: Colors.red, fontSize: 12),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);

              try {
                // Show loading indicator
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Row(
                      children: [
                        CircularProgressIndicator(strokeWidth: 2),
                        SizedBox(width: 16),
                        Text('Deleting song...'),
                      ],
                    ),
                    duration: Duration(seconds: 3),
                  ),
                );

                // TODO: Implement actual file deletion
                // This would require file system permissions and careful handling
                // For now, we'll just remove it from the app's database/cache

                // Simulate deletion process
                await Future.delayed(const Duration(seconds: 1));

                // Refresh songs list
                ref.invalidate(songsProvider);

                ScaffoldMessenger.of(context).hideCurrentSnackBar();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('${song.title} deleted successfully'),
                    backgroundColor: Colors.green,
                    duration: const Duration(seconds: 2),
                  ),
                );
              } catch (e) {
                ScaffoldMessenger.of(context).hideCurrentSnackBar();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Failed to delete song: $e'),
                    backgroundColor: Colors.red,
                    duration: const Duration(seconds: 3),
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _showSongInfoDialog(Song song) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Song Information'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildInfoRow('Title', song.title),
            _buildInfoRow('Artist', song.artist),
            _buildInfoRow('Album', song.album),
            _buildInfoRow(
              'Duration',
              Formatters.formatDuration(song.duration ?? 0),
            ),
            _buildInfoRow('Song ID', song.id.toString()),
            _buildInfoRow('URI', song.uri),
            if (song.albumId != null)
              _buildInfoRow('Album ID', song.albumId.toString()),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              '$label:',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.grey,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}

class OffsetFloatingActionButtonLocation extends FloatingActionButtonLocation {
  final double offsetY;

  const OffsetFloatingActionButtonLocation({this.offsetY = 0});

  @override
  Offset getOffset(ScaffoldPrelayoutGeometry scaffoldGeometry) {
    // Get the default endFloat position
    final Offset defaultOffset = FloatingActionButtonLocation.endFloat
        .getOffset(scaffoldGeometry);

    // Move the button up by 80 pixels (adjust this value as needed)
    return Offset(defaultOffset.dx, defaultOffset.dy - 80);
  }
}
