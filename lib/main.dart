import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:snortify/providers/playback_provider.dart';
import 'package:snortify/providers/favorites_provider.dart';
import 'package:snortify/screens/splash_screen.dart';
import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:snortify/services/audio_handler.dart';
import 'package:snortify/services/download_service.dart';

late final AppAudioHandler audioHandler;

Future<void> main() async {
  debugPrint('MAIN: Application starting up...');
  WidgetsFlutterBinding.ensureInitialized();

  try {
    debugPrint('MAIN: Initializing AudioSession...');
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.music());
    debugPrint('MAIN: AudioSession configured successfully.');
  } catch (e, stack) {
    debugPrint('MAIN: AudioSession configuration error: $e\n$stack');
  }

  try {
    debugPrint('MAIN: Initializing Supabase...');
    await Supabase.initialize(
      url: 'https://wbjzagagthoijygcrmdo.supabase.co',
      publishableKey:
          'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6IndianphZ2FndGhvaWp5Z2NybWRvIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTA4Mjg0MDYsImV4cCI6MjEwNjQwNDQwNn0.fdN-QOnIOT4OxyVJUgFG-qNCtDhU8qcWC2vb3RG8Bn0',
    );
    debugPrint('MAIN: Supabase initialized successfully.');
  } catch (e, stack) {
    debugPrint('MAIN: Supabase initialization error: $e\n$stack');
  }

  try {
    debugPrint('MAIN: Initializing AudioService...');
    audioHandler = await AudioService.init(
      builder: () => AppAudioHandler(),
      config: const AudioServiceConfig(
        androidNotificationChannelId: 'com.snortify.music.audio',
        androidNotificationChannelName: 'Music Playback',
        androidNotificationOngoing: true,
        androidStopForegroundOnPause: true,
        androidNotificationIcon: 'drawable/ic_stat_music_note',
      ),
    );
    debugPrint('MAIN: AudioService initialized and registered successfully.');
  } catch (e, stack) {
    debugPrint('MAIN: CRITICAL - Native media-session initialization failed in AudioService.init(): $e\n$stack');
    rethrow;
  }

  try {
    await DownloadService.instance.init();
    debugPrint('MAIN: DownloadService initialized. Directory: ${DownloadService.instance.downloadsDirectoryPath}');
  } catch (e) {
    debugPrint('MAIN: DownloadService init error: $e');
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => PlaybackProvider(audioHandler)),
        ChangeNotifierProvider(create: (_) => FavoritesProvider()),
      ],
      child: const MusicPlayerApp(),
    ),
  );
  debugPrint('MAIN: runApp executed.');
}

class MusicPlayerApp extends StatelessWidget {
  const MusicPlayerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Snortify Redesign',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      // SplashScreen checks the session and routes to AuthScreen or MainLayout.
      home: const SplashScreen(),
    );
  }
}
