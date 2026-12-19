# Snortify — Flutter Music Streaming Application

A feature-rich music streaming application built with **Flutter**, backed by **Supabase** (PostgreSQL with RLS), **just_audio**, and **audio_service**.

---

## 1. Project Overview & Architecture

- **Framework**: Flutter (Dart ^3.12.2, Material 3 Dark Theme).
- **State Management**: Provider (`ChangeNotifierProvider`, `Consumer`) via `PlaybackProvider` and `FavoritesProvider`.
- **Audio Playback**: `just_audio` paired with `audio_service` (`BaseAudioHandler`, `AudioSession`) supporting background audio playback, lock screen controls, and media buttons.
- **Backend & Database**: Supabase Flutter SDK (`supabase_flutter`) with PostgreSQL database tables secured by Row Level Security (RLS).

---

## 2. Key Features & Implementation Details

### A. Persistent User Data & Playback State
- **Tables**: `user_favorites` and `user_playback_state` (see `supabase/user_data.sql`).
- **Playback Restoration**: `PlaybackProvider` periodically (every 12 seconds) checkpoints playback state (current song ID, position, queue, shuffle, repeat) to Supabase. On startup, state is restored without auto-playing.
- **Favourites**: `FavoritesProvider` manages optimistic updates and pending request tracking for user favorite song IDs, keeping hearts across the mini-player, library, and detail screens in sync.

### B. Android Foreground Service & Notification Fix
- **Crash Resolved**: `BadForegroundServiceNotificationException` during foreground service startup.
- **Solution**: A dedicated monochrome white small icon (`ic_stat_music_note.png`) placed in `android/app/src/main/res/drawable/` and configured in `lib/main.dart`:
  ```dart
  config: const AudioServiceConfig(
    androidNotificationChannelId: 'com.snortify.music.audio',
    androidNotificationChannelName: 'Music Playback',
    androidNotificationOngoing: true,
    androidStopForegroundOnPause: true,
    androidNotificationIcon: 'drawable/ic_stat_music_note',
  ),
  ```

### C. App Icon & Splash Screen
- **App Logo**: `assets/songs/app_logo.jpg` used for splash screen and generated app icons.
- **Launcher Icons**: Configured via `flutter_launcher_icons` in `pubspec.yaml` generating Android & iOS icons and adaptive icon backgrounds (`#121212`).
- **Splash Screen**: `SplashScreen` (`lib/screens/splash_screen.dart`) features fade-in animation, logo with shadow styling, and automatic auth session routing to `AuthScreen` or `MainLayout`.

---

## 3. Database Schema & RLS Setup (`supabase/user_data.sql`)

- **`user_favorites`**:
  - `user_id` (UUID, references `auth.users`)
  - `song_id` (TEXT)
  - Primary Key: `(user_id, song_id)`
  - RLS Enabled: Users can SELECT, INSERT, DELETE their own rows (`auth.uid() = user_id`).

- **`user_playback_state`**:
  - `user_id` (UUID, references `auth.users`, Primary Key)
  - `song_id` (TEXT)
  - `position_ms` (BIGINT)
  - `shuffle_mode` (BOOLEAN)
  - `repeat_mode` (TEXT / INT)
  - `queue_song_ids` (TEXT[])
  - `updated_at` (TIMESTAMPTZ)
  - RLS Enabled: Users can ALL (select/insert/update/delete) their own row (`auth.uid() = user_id`).

---

## 4. Useful Commands

- **Run app**: `flutter run`
- **Analyze static code**: `flutter analyze`
- **Run tests**: `flutter test`
- **Generate launcher icons**: `flutter pub run flutter_launcher_icons:main`

---

## 5. Repository Structure
- `lib/main.dart` — App initialization, Supabase config, AudioService registration, multi-provider setup.
- `lib/providers/playback_provider.dart` — Playback state, queue, persistence checkpointing, restoration.
- `lib/providers/favorites_provider.dart` — Favourites state and Supabase syncing.
- `lib/repository/music_repository.dart` — Database queries and remote API calls.
- `lib/services/audio_handler.dart` — `BaseAudioHandler` implementation bridging `just_audio` and `audio_service`.
- `lib/screens/` — UI screens (Splash, Auth, MainLayout, Library, Search, NowPlaying, Admin Upload).
- `android/app/src/main/res/drawable/ic_stat_music_note.png` — Notification monochrome icon.
