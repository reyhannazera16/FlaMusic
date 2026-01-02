import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:on_audio_query/on_audio_query.dart';
import '../../core/providers.dart';
import '../../utils/formatters.dart';
import '../widgets/mini_player.dart';
import 'player_screen.dart';
import 'playlist_screen.dart';
import 'favorite_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final songsAsync = ref.watch(songsProvider);
    final searchResultsAsync = ref.watch(searchResultsProvider);
    final playerState = ref.watch(playerProvider);

    return Scaffold(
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
            : const Text('FlaMusic'),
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
          PopupMenuButton<String>(
            onSelected: (value) {
              switch (value) {
                case 'dark_mode':
                  final currentTheme = ref.read(themeProvider);
                  ref
                      .read(themeProvider.notifier)
                      .state = currentTheme == ThemeMode.dark
                      ? ThemeMode.light
                      : ThemeMode.dark;
                  break;
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'dark_mode',
                child: Row(
                  children: [
                    Icon(Icons.brightness_6),
                    SizedBox(width: 8),
                    Text('Toggle Theme'),
                  ],
                ),
              ),
            ],
          ),
        ],
        bottom: _isSearching
            ? null
            : TabBar(
                controller: _tabController,
                tabs: const [
                  Tab(text: 'Songs', icon: Icon(Icons.music_note)),
                  Tab(text: 'Albums', icon: Icon(Icons.album)),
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
                      _buildAlbumsTab(),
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
    );
  }

  Widget _buildSongsList(AsyncValue songsAsync) {
    return songsAsync.when(
      data: (songs) => songs.isEmpty
          ? const Center(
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
                    'Make sure you have audio files on your device and granted storage permission',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            )
          : ListView.builder(
              itemCount: songs.length,
              itemBuilder: (context, index) {
                final song = songs[index];
                return ListTile(
                  leading: QueryArtworkWidget(
                    id: song.albumId ?? 0,
                    type: ArtworkType.ALBUM,
                    nullArtworkWidget: const CircleAvatar(
                      child: Icon(Icons.music_note),
                    ),
                  ),
                  title: Text(
                    song.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    '${song.artist} • ${song.album}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Text(
                    Formatters.formatDuration(song.duration),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  onTap: () {
                    ref
                        .read(playerProvider.notifier)
                        .playSong(song, playlist: songs);
                  },
                  onLongPress: () {
                    _showSongOptions(song);
                  },
                );
              },
            ),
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
                  leading: QueryArtworkWidget(
                    id: song.albumId ?? 0,
                    type: ArtworkType.ALBUM,
                    nullArtworkWidget: const CircleAvatar(
                      child: Icon(Icons.music_note),
                    ),
                  ),
                  title: Text(song.title),
                  subtitle: Text('${song.artist} • ${song.album}'),
                  trailing: Text(Formatters.formatDuration(song.duration)),
                  onTap: () {
                    ref.read(playerProvider.notifier).playSong(song);
                  },
                );
              },
            ),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => Center(child: Text('Error: $error')),
    );
  }

  Widget _buildAlbumsTab() {
    return const Center(child: Text('Albums view - Coming soon!'));
  }

  void _showSongOptions(song) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.playlist_add),
            title: const Text('Add to Playlist'),
            onTap: () {
              Navigator.pop(context);
              _showAddToPlaylistDialog(song);
            },
          ),
          ListTile(
            leading: const Icon(Icons.favorite),
            title: const Text('Add to Favorites'),
            onTap: () {
              Navigator.pop(context);
              ref.read(audioRepositoryProvider).toggleFavorite(song.id);
              ref.read(favoritesProvider.future);
            },
          ),
        ],
      ),
    );
  }

  void _showCreatePlaylistDialog() {
    final TextEditingController controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Create Playlist'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(labelText: 'Playlist Name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              if (controller.text.isNotEmpty) {
                await ref
                    .read(audioRepositoryProvider)
                    .createPlaylist(controller.text);
                ref.read(playlistsProvider.future);
                if (mounted) Navigator.pop(context);
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  void _showAddToPlaylistDialog(song) {
    final playlistsAsync = ref.read(playlistsProvider);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add to Playlist'),
        content: SizedBox(
          width: double.maxFinite,
          child: playlistsAsync.when(
            data: (playlists) => ListView.builder(
              shrinkWrap: true,
              itemCount: playlists.length,
              itemBuilder: (context, index) {
                final playlist = playlists[index];
                return ListTile(
                  title: Text(playlist.name),
                  onTap: () async {
                    await ref
                        .read(audioRepositoryProvider)
                        .addSongToPlaylist(playlist.id, song.id);
                    ref.read(playlistsProvider.future);
                    if (mounted) Navigator.pop(context);
                  },
                );
              },
            ),
            loading: () => const CircularProgressIndicator(),
            error: (error, stack) => Text('Error: $error'),
          ),
        ),
      ),
    );
  }
}
