class LyricLine {
  final Duration timestamp;
  final String text;
  final bool isActive;

  const LyricLine({
    required this.timestamp,
    required this.text,
    this.isActive = false,
  });

  LyricLine copyWith({Duration? timestamp, String? text, bool? isActive}) {
    return LyricLine(
      timestamp: timestamp ?? this.timestamp,
      text: text ?? this.text,
      isActive: isActive ?? this.isActive,
    );
  }
}

class LyricsData {
  final String artist;
  final String title;
  final List<LyricLine> lines;
  final bool isLoading;
  final String? error;

  const LyricsData({
    required this.artist,
    required this.title,
    this.lines = const [],
    this.isLoading = false,
    this.error,
  });

  LyricsData copyWith({
    String? artist,
    String? title,
    List<LyricLine>? lines,
    bool? isLoading,
    String? error,
  }) {
    return LyricsData(
      artist: artist ?? this.artist,
      title: title ?? this.title,
      lines: lines ?? this.lines,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
    );
  }

  List<LyricLine> getLinesWithActiveState(Duration currentPosition) {
    if (lines.isEmpty) return [];

    final currentMillis = currentPosition.inMilliseconds;
    int activeIndex = -1;

    // Find the active line with improved timing logic
    for (int i = 0; i < lines.length; i++) {
      final lineTime = lines[i].timestamp.inMilliseconds;
      final nextLineTime = (i + 1 < lines.length)
          ? lines[i + 1].timestamp.inMilliseconds
          : lineTime + 8000; // 8 seconds buffer for last line

      // Line is active if:
      // 1. Current time is past line timestamp
      // 2. Current time is before next line (with 1 second early activation)
      if (lineTime <= currentMillis && currentMillis < (nextLineTime - 1000)) {
        activeIndex = i;
        break;
      }
    }

    // If no active line found, find the closest upcoming line
    if (activeIndex == -1) {
      for (int i = 0; i < lines.length; i++) {
        if (lines[i].timestamp.inMilliseconds > currentMillis) {
          // Activate line if within 2 seconds of its time
          if (lines[i].timestamp.inMilliseconds - currentMillis <= 2000) {
            activeIndex = i;
          }
          break;
        }
      }
    }

    return lines.asMap().entries.map((entry) {
      final index = entry.key;
      final line = entry.value;
      return line.copyWith(isActive: index == activeIndex);
    }).toList();
  }
}
