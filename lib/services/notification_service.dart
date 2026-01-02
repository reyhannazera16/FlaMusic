import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../domain/entities/song.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  bool _isInitialized = false;

  Future<void> initialize() async {
    if (_isInitialized) return;

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/launcher_icon');

    const InitializationSettings initializationSettings =
        InitializationSettings(android: initializationSettingsAndroid);

    await _flutterLocalNotificationsPlugin.initialize(initializationSettings);

    // Create notification channel for better control
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      'music_playback',
      'Music Playback',
      description: 'Notifications for currently playing music',
      importance: Importance.max,
      playSound: false,
      enableVibration: false,
      showBadge: false,
    );

    await _flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(channel);

    _isInitialized = true;
    print('DEBUG: NotificationService initialized successfully');
  }

  Future<void> showNowPlayingNotification(Song song) async {
    await initialize();

    const AndroidNotificationDetails androidNotificationDetails =
        AndroidNotificationDetails(
          'music_playback',
          'Music Playback',
          channelDescription: 'Notifications for currently playing music',
          importance: Importance.max, // Changed to max for better visibility
          priority: Priority.high, // Changed to high for better visibility
          ongoing: true,
          autoCancel: false,
          showWhen: false,
          playSound: false,
          enableVibration: false,
          icon: '@mipmap/launcher_icon',
          largeIcon: DrawableResourceAndroidBitmap('@mipmap/launcher_icon'),
          color: Color(
            0xFF2196F3,
          ), // Blue color for better contrast in all modes
          colorized: true,
          visibility: NotificationVisibility.public,
          category: AndroidNotificationCategory.transport,
          ticker: 'Music is playing', // Added ticker for better visibility
          subText: 'FlaMusic', // Added subtext for app identification
          when: null, // Ensure no timestamp
          usesChronometer: false,
          styleInformation: MediaStyleInformation(
            htmlFormatContent: true,
            htmlFormatTitle: true,
          ),
        );

    const NotificationDetails notificationDetails = NotificationDetails(
      android: androidNotificationDetails,
    );

    await _flutterLocalNotificationsPlugin.show(
      1, // Notification ID
      'Now Playing: ${song.title}', // More descriptive title
      'Artist: ${song.artist} | Album: ${song.album}', // Better formatted body
      notificationDetails,
    );

    print(
      'DEBUG: Now playing notification shown - ${song.title} by ${song.artist}',
    );
  }

  Future<void> hideNowPlayingNotification() async {
    await _flutterLocalNotificationsPlugin.cancel(1);
    print('DEBUG: Now playing notification hidden');
  }

  Future<void> updateNowPlayingNotification(Song song) async {
    await showNowPlayingNotification(song);
  }
}
