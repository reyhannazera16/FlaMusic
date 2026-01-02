import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers.dart';
import '../../services/lyrics_service.dart';
import '../../domain/entities/lyric_line.dart';
import '../widgets/app_logo.dart';

class PlayerScreen extends ConsumerStatefulWidget {
  const PlayerScreen({super.key});

  @override
  ConsumerState<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends ConsumerState<PlayerScreen>
    with TickerProviderStateMixin {
  late AnimationController _rotationController;
  late AnimationController _slideController;
  late ScrollController _lyricsScrollController;
  bool _isDragging = false;
  double _dragValue = 0.0;
  bool _showLyrics = false;
  int _lyricsOffset = 0; // Offset in seconds for lyrics sync adjustment
  bool _autoScrollEnabled = true; // Control auto-scroll behavior

  @override
  void initState() {
    super.initState();
    _rotationController = AnimationController(
      duration: const Duration(seconds: 20),
      vsync: this,
    )..repeat();

    _slideController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );

    _lyricsScrollController = ScrollController();

    // Start entrance animation
    _slideController.forward();
  }

  @override
  void dispose() {
    _rotationController.dispose();
    _slideController.dispose();
    _lyricsScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final playerState = ref.watch(playerProvider);
    final currentSong = playerState.currentSong;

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

    // Control rotation based on playing state
    if (playerState.isPlaying && !_rotationController.isAnimating) {
      _rotationController.repeat();
    } else if (!playerState.isPlaying && _rotationController.isAnimating) {
      _rotationController.stop();
    }

    if (currentSong == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Music Player'), centerTitle: true),
        body: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.music_note, size: 64, color: Colors.grey),
              SizedBox(height: 16),
              Text(
                'No song selected',
                style: TextStyle(fontSize: 18, color: Colors.grey),
              ),
            ],
          ),
        ),
      );
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: statusBarStyle,
      child: Scaffold(
        appBar: AppBar(
          title: Row(
            children: [
              const AppLogo(size: 28),
              const SizedBox(width: 8),
              const Text('Now Playing'),
            ],
          ),
          centerTitle: false,
          elevation: 0,
          backgroundColor: Colors.transparent,
          actions: [
            IconButton(
              icon: Icon(
                _showLyrics ? Icons.queue_music : Icons.lyrics,
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white
                    : Colors.black87,
              ),
              onPressed: () {
                setState(() {
                  _showLyrics = !_showLyrics;
                });
              },
              tooltip: _showLyrics ? 'Hide Lyrics' : 'Show Lyrics',
            ),
          ],
        ),
        body: LayoutBuilder(
          builder: (context, constraints) {
            final screenHeight = constraints.maxHeight;
            final screenWidth = constraints.maxWidth;
            final isLandscape = screenWidth > screenHeight;

            return Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Theme.of(context).primaryColor.withOpacity(0.8),
                    Theme.of(context).scaffoldBackgroundColor,
                  ],
                ),
              ),
              child: SafeArea(
                child: SlideTransition(
                  position:
                      Tween<Offset>(
                        begin: const Offset(0, 1),
                        end: Offset.zero,
                      ).animate(
                        CurvedAnimation(
                          parent: _slideController,
                          curve: Curves.easeOutBack,
                        ),
                      ),
                  child: isLandscape
                      ? _buildLandscapeLayout(
                          screenWidth,
                          screenHeight,
                          currentSong,
                          playerState,
                        )
                      : _buildPortraitLayout(
                          screenWidth,
                          screenHeight,
                          currentSong,
                          playerState,
                        ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildPortraitLayout(
    double screenWidth,
    double screenHeight,
    currentSong,
    playerState,
  ) {
    final albumArtSize = screenWidth * 0.7;

    return Padding(
      padding: EdgeInsets.all(screenWidth * 0.06),
      child: Column(
        children: [
          SizedBox(height: screenHeight * 0.02),

          if (!_showLyrics) ...[
            // Album Art with rotation animation
            Expanded(
              flex: 3,
              child: Center(
                child: Hero(
                  tag: 'album_art_${currentSong.id}',
                  child: AnimatedBuilder(
                    animation: _rotationController,
                    builder: (context, child) {
                      return Transform.rotate(
                        angle: _rotationController.value * 2 * 3.14159,
                        child: Container(
                          width: albumArtSize,
                          height: albumArtSize,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: [
                                Theme.of(context).primaryColor,
                                Theme.of(context).primaryColor.withOpacity(0.7),
                              ],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.3),
                                blurRadius: 20,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          child: Center(
                            child: AppLogo(
                              size: albumArtSize * 0.6,
                              animated: playerState.isPlaying,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ] else ...[
            // Lyrics Display
            Expanded(
              flex: 3,
              child: _buildLyricsSection(screenWidth, currentSong, playerState),
            ),
          ],

          SizedBox(height: screenHeight * 0.04),

          // Song Information
          Expanded(
            flex: 2,
            child: _buildSongInfo(screenWidth, currentSong, playerState),
          ),

          SizedBox(height: screenHeight * 0.02),

          // Control Buttons
          _buildControlButtons(screenWidth, playerState),

          SizedBox(height: screenHeight * 0.02),
        ],
      ),
    );
  }

  Widget _buildLandscapeLayout(
    double screenWidth,
    double screenHeight,
    currentSong,
    playerState,
  ) {
    final albumArtSize = screenHeight * 0.6;

    return Padding(
      padding: EdgeInsets.all(screenWidth * 0.04),
      child: Row(
        children: [
          if (!_showLyrics) ...[
            // Left side - Album Art
            Expanded(
              flex: 2,
              child: Center(
                child: Hero(
                  tag: 'album_art_${currentSong.id}',
                  child: AnimatedBuilder(
                    animation: _rotationController,
                    builder: (context, child) {
                      return Transform.rotate(
                        angle: _rotationController.value * 2 * 3.14159,
                        child: Container(
                          width: albumArtSize,
                          height: albumArtSize,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: [
                                Theme.of(context).primaryColor,
                                Theme.of(context).primaryColor.withOpacity(0.7),
                              ],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.3),
                                blurRadius: 20,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          child: Center(
                            child: AppLogo(
                              size: albumArtSize * 0.6,
                              animated: playerState.isPlaying,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),

            SizedBox(width: screenWidth * 0.04),

            // Right side - Info and Controls
            Expanded(
              flex: 3,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildSongInfo(screenWidth * 0.6, currentSong, playerState),
                  SizedBox(height: screenHeight * 0.04),
                  _buildControlButtons(screenWidth * 0.6, playerState),
                ],
              ),
            ),
          ] else ...[
            // Lyrics in landscape
            Expanded(
              flex: 2,
              child: _buildLyricsSection(
                screenWidth * 0.4,
                currentSong,
                playerState,
              ),
            ),

            SizedBox(width: screenWidth * 0.04),

            // Controls side
            Expanded(
              flex: 3,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildSongInfo(screenWidth * 0.6, currentSong, playerState),
                  SizedBox(height: screenHeight * 0.04),
                  _buildControlButtons(screenWidth * 0.6, playerState),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSongInfo(double availableWidth, currentSong, playerState) {
    return Column(
      children: [
        // Song Title
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: Text(
            currentSong.title,
            key: ValueKey(currentSong.title),
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: Theme.of(context).brightness == Brightness.dark
                  ? Colors.white
                  : Colors.black87,
              fontSize: availableWidth * 0.06,
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),

        SizedBox(height: availableWidth * 0.02),

        // Artist
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: Text(
            currentSong.artist,
            key: ValueKey(currentSong.artist),
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: Theme.of(context).brightness == Brightness.dark
                  ? Colors.white.withOpacity(0.8)
                  : Colors.black87.withOpacity(0.8),
              fontSize: availableWidth * 0.045,
            ),
            textAlign: TextAlign.center,
          ),
        ),

        SizedBox(height: availableWidth * 0.01),

        // Album
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: Text(
            currentSong.album,
            key: ValueKey(currentSong.album),
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).brightness == Brightness.dark
                  ? Colors.white.withOpacity(0.6)
                  : Colors.black54,
              fontSize: availableWidth * 0.035,
            ),
            textAlign: TextAlign.center,
          ),
        ),

        SizedBox(height: availableWidth * 0.08),

        // Progress Bar and Duration
        _buildProgressSection(availableWidth, playerState),
      ],
    );
  }

  Widget _buildProgressSection(double availableWidth, playerState) {
    // Safe duration handling to prevent type casting issues
    final currentPosition = playerState.position.inMilliseconds.toDouble();
    final totalDuration = (playerState.duration.inMilliseconds > 0)
        ? playerState.duration.inMilliseconds.toDouble()
        : 1.0;

    final sliderValue = _isDragging
        ? _dragValue.clamp(0.0, totalDuration)
        : currentPosition.clamp(0.0, totalDuration);

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final secondaryTextColor = isDark ? Colors.white70 : Colors.black54;
    final activeTrackColor = isDark
        ? Colors.white
        : Theme.of(context).primaryColor;
    final inactiveTrackColor = isDark
        ? Colors.white.withOpacity(0.3)
        : Theme.of(context).primaryColor.withOpacity(0.3);

    return Column(
      children: [
        // Progress Slider
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 4,
            thumbShape: RoundSliderThumbShape(
              enabledThumbRadius: availableWidth * 0.02,
            ),
            overlayShape: RoundSliderOverlayShape(
              overlayRadius: availableWidth * 0.04,
            ),
            activeTrackColor: activeTrackColor,
            inactiveTrackColor: inactiveTrackColor,
            thumbColor: activeTrackColor,
          ),
          child: Slider(
            value: sliderValue,
            min: 0.0,
            max: totalDuration,
            onChanged: totalDuration > 1.0
                ? (value) {
                    setState(() {
                      _isDragging = true;
                      _dragValue = value;
                    });
                  }
                : null,
            onChangeEnd: totalDuration > 1.0
                ? (value) {
                    ref
                        .read(playerProvider.notifier)
                        .seek(Duration(milliseconds: value.round()));
                    setState(() {
                      _isDragging = false;
                    });
                  }
                : null,
          ),
        ),

        // Time Labels
        Padding(
          padding: EdgeInsets.symmetric(horizontal: availableWidth * 0.04),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _isDragging
                    ? _formatDuration(
                        Duration(milliseconds: _dragValue.round()),
                      )
                    : _formatDuration(playerState.position),
                style: TextStyle(
                  color: secondaryTextColor,
                  fontSize: availableWidth * 0.03,
                ),
              ),
              Text(
                _formatDuration(playerState.duration),
                style: TextStyle(
                  color: secondaryTextColor,
                  fontSize: availableWidth * 0.03,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildControlButtons(double availableWidth, playerState) {
    final buttonSize = availableWidth * 0.12;
    final playButtonSize = availableWidth * 0.16;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final iconColor = isDark ? Colors.white : Colors.black87;
    final inactiveIconColor = isDark
        ? Colors.white.withOpacity(0.6)
        : Colors.black54;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        // Shuffle
        IconButton(
          onPressed: () => ref.read(playerProvider.notifier).toggleShuffle(),
          icon: Icon(
            Icons.shuffle,
            color: playerState.isShuffling ? iconColor : inactiveIconColor,
            size: buttonSize,
          ),
        ),

        // Previous
        IconButton(
          onPressed: () => ref.read(playerProvider.notifier).seekToPrevious(),
          icon: Icon(
            Icons.skip_previous,
            color: iconColor,
            size: buttonSize * 1.2,
          ),
        ),

        // Play/Pause
        Container(
          width: playButtonSize,
          height: playButtonSize,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isDark ? Colors.white : Theme.of(context).primaryColor,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.3),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: IconButton(
            onPressed: () {
              if (playerState.isPlaying) {
                ref.read(playerProvider.notifier).pause();
              } else {
                ref.read(playerProvider.notifier).play();
              }
            },
            icon: Icon(
              playerState.isPlaying ? Icons.pause : Icons.play_arrow,
              color: isDark ? Theme.of(context).primaryColor : Colors.white,
              size: playButtonSize * 0.5,
            ),
          ),
        ),

        // Next
        IconButton(
          onPressed: () => ref.read(playerProvider.notifier).seekToNext(),
          icon: Icon(Icons.skip_next, color: iconColor, size: buttonSize * 1.2),
        ),

        // Repeat
        IconButton(
          onPressed: () => ref.read(playerProvider.notifier).toggleRepeat(),
          icon: Icon(
            playerState.repeatMode == RepeatMode.none
                ? Icons.repeat
                : playerState.repeatMode == RepeatMode.all
                ? Icons.repeat
                : Icons.repeat_one,
            color: playerState.repeatMode == RepeatMode.none
                ? inactiveIconColor
                : iconColor,
            size: buttonSize,
          ),
        ),
      ],
    );
  }

  Widget _buildLyricsSection(double availableWidth, currentSong, playerState) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Consumer(
      builder: (context, ref, child) {
        // Create stable key for provider
        final songKey = '${currentSong.artist}|||${currentSong.title}';
        final lyricsAsync = ref.watch(currentLyricsProvider(songKey));

        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: isDark
                ? Colors.black.withOpacity(0.2)
                : Colors.white.withOpacity(0.8),
            border: Border.all(
              color: isDark
                  ? Colors.white.withOpacity(0.1)
                  : Colors.grey.withOpacity(0.3),
              width: 1,
            ),
          ),
          child: lyricsAsync.when(
            loading: () => Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(
                      isDark ? Colors.white : Theme.of(context).primaryColor,
                    ),
                    strokeWidth: 2,
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Loading lyrics...',
                    style: TextStyle(
                      color: isDark ? Colors.white70 : Colors.black54,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            error: (error, stack) => Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.error_outline,
                    color: isDark ? Colors.white54 : Colors.black45,
                    size: availableWidth * 0.1,
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Could not load lyrics',
                    style: TextStyle(
                      color: isDark ? Colors.white70 : Colors.black54,
                      fontSize: availableWidth * 0.035,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Error: $error',
                    style: TextStyle(
                      color: isDark ? Colors.white54 : Colors.black45,
                      fontSize: availableWidth * 0.025,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            data: (lyricsData) {
              if (lyricsData.lines.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.music_note,
                        color: isDark ? Colors.white54 : Colors.black45,
                        size: availableWidth * 0.1,
                      ),
                      SizedBox(height: 16),
                      Text(
                        'No lyrics available',
                        style: TextStyle(
                          color: isDark ? Colors.white70 : Colors.black54,
                          fontSize: availableWidth * 0.035,
                        ),
                      ),
                    ],
                  ),
                );
              }

              // Apply lyrics offset for sync adjustment
              final adjustedPosition = Duration(
                milliseconds:
                    playerState.position.inMilliseconds +
                    (_lyricsOffset * 1000),
              );
              final linesWithActiveState = lyricsData.getLinesWithActiveState(
                adjustedPosition,
              );

              // Auto-scroll to active line
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (_autoScrollEnabled) {
                  _scrollToActiveLine(linesWithActiveState);
                }
              });

              return Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    // Header with timing controls
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          Icon(
                            Icons.lyrics,
                            color: isDark ? Colors.white70 : Colors.black54,
                            size: availableWidth * 0.05,
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Lyrics',
                              style: TextStyle(
                                color: isDark ? Colors.white : Colors.black87,
                                fontSize: availableWidth * 0.04,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          // Timing adjustment controls
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Auto-scroll toggle button
                              IconButton(
                                onPressed: () {
                                  setState(() {
                                    _autoScrollEnabled = !_autoScrollEnabled;
                                  });
                                },
                                icon: Icon(
                                  _autoScrollEnabled
                                      ? Icons.auto_awesome_motion
                                      : Icons.pan_tool,
                                  color: _autoScrollEnabled
                                      ? Colors.greenAccent
                                      : (isDark
                                            ? Colors.white70
                                            : Colors.black54),
                                  size: availableWidth * 0.04,
                                ),
                                tooltip: _autoScrollEnabled
                                    ? 'Disable Auto-scroll'
                                    : 'Enable Auto-scroll',
                                padding: EdgeInsets.zero,
                                constraints: BoxConstraints(
                                  minWidth: availableWidth * 0.08,
                                  minHeight: availableWidth * 0.08,
                                ),
                              ),
                              SizedBox(width: 4),
                              IconButton(
                                onPressed: () {
                                  setState(() {
                                    _lyricsOffset = (_lyricsOffset - 1).clamp(
                                      -30,
                                      30,
                                    );
                                  });
                                },
                                icon: Icon(
                                  Icons.fast_rewind,
                                  color: isDark
                                      ? Colors.white70
                                      : Colors.black54,
                                  size: availableWidth * 0.04,
                                ),
                                tooltip: 'Lyrics earlier (-1s)',
                                padding: EdgeInsets.zero,
                                constraints: BoxConstraints(
                                  minWidth: availableWidth * 0.08,
                                  minHeight: availableWidth * 0.08,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? Colors.white.withOpacity(0.1)
                                      : Colors.black.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '${_lyricsOffset >= 0 ? '+' : ''}${_lyricsOffset}s',
                                  style: TextStyle(
                                    color: isDark
                                        ? Colors.white
                                        : Colors.black87,
                                    fontSize: availableWidth * 0.025,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              IconButton(
                                onPressed: () {
                                  setState(() {
                                    _lyricsOffset = (_lyricsOffset + 1).clamp(
                                      -30,
                                      30,
                                    );
                                  });
                                },
                                icon: Icon(
                                  Icons.fast_forward,
                                  color: isDark
                                      ? Colors.white70
                                      : Colors.black54,
                                  size: availableWidth * 0.04,
                                ),
                                tooltip: 'Lyrics later (+1s)',
                                padding: EdgeInsets.zero,
                                constraints: BoxConstraints(
                                  minWidth: availableWidth * 0.08,
                                  minHeight: availableWidth * 0.08,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Divider(
                      color: isDark ? Colors.white24 : Colors.black26,
                      height: 1,
                    ),
                    SizedBox(height: 8),
                    // Lyrics List
                    Expanded(
                      child: NotificationListener<ScrollNotification>(
                        onNotification: (ScrollNotification scrollInfo) {
                          // Disable auto-scroll when user manually scrolls
                          if (scrollInfo is ScrollStartNotification &&
                              scrollInfo.dragDetails != null) {
                            setState(() {
                              _autoScrollEnabled = false;
                            });
                          }
                          return true;
                        },
                        child: ListView.builder(
                          controller: _lyricsScrollController,
                          itemCount: linesWithActiveState.length,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          itemBuilder: (context, index) {
                            final line = linesWithActiveState[index];
                            return _buildLyricLine(line, availableWidth);
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildLyricLine(LyricLine line, double availableWidth) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      child: Text(
        line.text,
        style: TextStyle(
          color: line.isActive
              ? (isDark ? Colors.white : Colors.black87)
              : (isDark ? Colors.white.withOpacity(0.6) : Colors.black54),
          fontSize: line.isActive
              ? availableWidth * 0.045
              : availableWidth * 0.04,
          fontWeight: line.isActive ? FontWeight.w600 : FontWeight.normal,
          height: 1.4,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }

  void _scrollToActiveLine(List<LyricLine> lines) {
    if (!_lyricsScrollController.hasClients) return;

    final activeIndex = lines.indexWhere((line) => line.isActive);
    if (activeIndex == -1) return;

    // Calculate the target scroll position
    const lineHeight = 60.0; // Approximate height of each line
    final targetOffset =
        (activeIndex * lineHeight) -
        (_lyricsScrollController.position.viewportDimension / 2);

    final maxScroll = _lyricsScrollController.position.maxScrollExtent;
    final clampedOffset = targetOffset.clamp(0.0, maxScroll);

    _lyricsScrollController.animateTo(
      clampedOffset,
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeInOut,
    );
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(duration.inMinutes);
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return '$minutes:$seconds';
  }
}
