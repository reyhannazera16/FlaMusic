import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers.dart';
import 'app_logo.dart';

class MiniPlayer extends ConsumerWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playerState = ref.watch(playerProvider);
    final currentSong = playerState.currentSong;

    if (currentSong == null) return const SizedBox.shrink();

    return LayoutBuilder(
      builder: (context, constraints) {
        final screenWidth = constraints.maxWidth;
        final isCompact = screenWidth < 600;

        return Container(
          height: isCompact ? 70 : 80,
          margin: EdgeInsets.all(isCompact ? 8 : 12),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Theme.of(context).primaryColor,
                Theme.of(context).primaryColor.withOpacity(0.8),
              ],
            ),
            borderRadius: BorderRadius.circular(isCompact ? 12 : 16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.2),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(isCompact ? 12 : 16),
              onTap: () {
                Navigator.pushNamed(context, '/player');
              },
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: isCompact ? 12 : 16,
                  vertical: isCompact ? 8 : 12,
                ),
                child: Row(
                  children: [
                    // Album Art with Logo
                    Hero(
                      tag: 'album_art_${currentSong.id}',
                      child: Container(
                        width: isCompact ? 48 : 56,
                        height: isCompact ? 48 : 56,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: [
                              Colors.white.withOpacity(0.3),
                              Colors.white.withOpacity(0.1),
                            ],
                          ),
                        ),
                        child: AppLogo(
                          size: isCompact ? 32 : 40,
                          animated: playerState.isPlaying,
                        ),
                      ),
                    ),

                    SizedBox(width: isCompact ? 12 : 16),

                    // Song Info
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            currentSong.title,
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: isCompact ? 14 : 16,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (!isCompact || currentSong.artist.isNotEmpty)
                            Text(
                              currentSong.artist,
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.8),
                                fontSize: isCompact ? 12 : 14,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                        ],
                      ),
                    ),

                    SizedBox(width: isCompact ? 8 : 12),

                    // Play/Pause Button
                    Container(
                      width: isCompact ? 40 : 48,
                      height: isCompact ? 40 : 48,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                      ),
                      child: IconButton(
                        padding: EdgeInsets.zero,
                        onPressed: () {
                          if (playerState.isPlaying) {
                            ref.read(playerProvider.notifier).pause();
                          } else {
                            ref.read(playerProvider.notifier).play();
                          }
                        },
                        icon: Icon(
                          playerState.isPlaying
                              ? Icons.pause
                              : Icons.play_arrow,
                          color: Theme.of(context).primaryColor,
                          size: isCompact ? 20 : 24,
                        ),
                      ),
                    ),

                    if (!isCompact) ...[
                      SizedBox(width: 8),
                      // Next Button (only on wider screens)
                      IconButton(
                        onPressed: () =>
                            ref.read(playerProvider.notifier).seekToNext(),
                        icon: Icon(
                          Icons.skip_next,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
