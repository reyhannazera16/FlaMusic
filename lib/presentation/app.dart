import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/providers.dart';
import 'screens/splash_screen.dart';
import 'screens/home_screen.dart';
import 'screens/player_screen.dart';

class FlaMusicApp extends ConsumerWidget {
  const FlaMusicApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeProvider);

    return MaterialApp(
      title: 'FlaMusic',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      themeMode: themeMode,
      home: const SplashScreen(),
      routes: {
        '/home': (context) => const HomeScreen(),
        '/player': (context) => const PlayerScreen(),
      },
      debugShowCheckedModeBanner: false,
    );
  }
}
