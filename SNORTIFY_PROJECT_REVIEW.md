# Snortify — Ultimate Flutter Music Streaming Application: Comprehensive Architecture & Technical Review

> **Prepared for Final Exam Review**  
> **Project Name**: Snortify  
> **Framework**: Flutter (Dart ^3.12.2, Material 3 Dark Theme)  
> **Backend & Database**: Supabase Flutter SDK (`supabase_flutter`), PostgreSQL with Row Level Security (RLS)  
> **Audio Engine**: `just_audio`, `audio_service`, `audio_session`, `just_audio_windows`  
> **External APIs**: Supabase REST/Storage API & LRCLIB Lyrics API

---

## 1. Executive Summary & Project Architecture

**Snortify** is a production-grade, feature-rich music streaming application built in Flutter. It mirrors modern streaming services (like Spotify/Apple Music) with robust multi-platform support (Android, iOS, Windows, macOS, Web), background audio playback, lock-screen/notification media controls, real-time favorite synchronization, cloud playback state persistence, and automatic lyrics fetching via LRCLIB.

### Architectural Pattern
- **State Management**: Provider Pattern (`ChangeNotifierProvider`, `Consumer`, `Selector`) via two core state providers:
  - `PlaybackProvider`: Manages the active queue, shuffle/repeat modes, playback position, streaming events, periodic database checkpointing, and state restoration.
  - `FavoritesProvider`: Manages optimistic updates and pending request tracking for user favorite songs, syncing heart states instantly across mini-player, library, and detail screens.
- **Audio Service Architecture**: Decouples UI playback triggers from native audio OS layers using `audio_service` (`BaseAudioHandler`) bridged directly to `just_audio`. This enables true background playback and lock-screen controls.
- **Backend Architecture**: Serverless PostgreSQL backend powered by Supabase with strict Row Level Security (RLS) ensuring data isolation and secure user authentication.

---

## 2. Complete File & Function Mapping

Every file in the codebase has a distinct responsibility. Here is the complete breakdown of where functions, classes, and logic reside:

| File Path | Core Responsibility & Key Components |
| :--- | :--- |
| `lib/main.dart` | Application entry point (`main()`). Initializes `AudioSession`, `Supabase`, `AudioService` (`AppAudioHandler` with notification icon), `DownloadService`, and wraps app in `MultiProvider`. |
| `lib/models/music_models.dart` | Data models (`Song`, `Album`, `Artist`, `Playlist`) with JSON serialization (`fromJson` / `toJson`). |
| `lib/repository/music_repository.dart` | Singleton data repository (`MusicRepository`). Handles all Supabase queries (`fetchFeaturedAlbums`, `fetchAlbumWithSongs`, `fetchSongsForAlbum`, `fetchTopSongs`, `searchAll`, `fetchPlaybackState`, `savePlaybackState`, `fetchFavoriteSongIds`, `toggleFavoriteSong`, etc.). |
| `lib/providers/playback_provider.dart` | ChangeNotifier managing audio playback state, queue manipulation, shuffle/repeat algorithms, duration streams, 12-second periodic state saving, and cloud state restoration. |
| `lib/providers/favorites_provider.dart` | ChangeNotifier managing user favorite song IDs, optimistic toggling, pending write locking, and local list synchronization. |
| `lib/services/audio_handler.dart` | `AppAudioHandler` extending `BaseAudioHandler` and `SeekHandler`. Bridges `AudioPlayer` streams with `AudioService` (`playbackState` and `mediaItem`) for OS media notifications. |
| `lib/services/lrclib_service.dart` | `LrcLibService` & `LrcLibCandidate`. Integrates with LRCLIB API (`/get` and `/search`) with fuzzy string matching and duration scoring confidence calculation. |
| `lib/services/download_service.dart` | Manages local directory storage (`path_provider`) for offline song caching and downloads. |
| `lib/screens/splash_screen.dart` | SplashScreen with fade-in animation, logo shadow, checking Supabase auth session, and routing to `AuthScreen` or `MainLayout`. |
| `lib/screens/auth_screen.dart` | User authentication screen (Sign In / Sign Up via Supabase Auth). |
| `lib/screens/main_layout.dart` | Responsive main shell routing between mobile bottom navigation / desktop sidebar, header, mini-player, and tab views. |
| `lib/screens/tabs/listen_now_screen.dart` | Home discovery tab featuring featured albums, top tracks, and editorial content shelves. |
| `lib/screens/tabs/browse_screen.dart` | Browse tab featuring new releases, genres, and mood playlists. |
| `lib/screens/tabs/search_screen.dart` | Real-time search screen querying songs, albums, and artists via `MusicRepository.searchAll`. |
| `lib/screens/tabs/radio_screen.dart` | Radio/station tab for endless music discovery. |
| `lib/screens/tabs/library_screen.dart` | User library tab showing favorite songs, playlists, downloaded tracks, and artists. |
| `lib/screens/album_detail_screen.dart` | Album detail view displaying cover art, album metadata, track list, play/shuffle buttons, and track actions. |
| `lib/screens/artist_view_screen.dart` | Artist profile screen showing artist bio, top songs, and discography albums. |
| `lib/screens/playlist_detail_screen.dart` | Playlist detail view displaying custom playlist tracks. |
| `lib/screens/fullscreen_player.dart` | Immersive full-screen player with dynamic background artwork, blur effects, seeking controls, shuffle/repeat, heart button, and lyrics trigger. |
| `lib/screens/fullscreen_lyrics_screen.dart` | Lyrics view fetching synchronized/plain lyrics via `LrcLibService`, auto-scrolling active lyric line in sync with `PlaybackProvider` position. |
| `lib/screens/admin/admin_dashboard.dart` | Admin control panel for catalog management. |
| `lib/screens/admin/upload_song_screen.dart` | Admin song upload form handling audio file selection, artwork upload to Supabase storage, metadata entry, and database insertion. |
| `lib/screens/admin/manage_songs_screen.dart` | Admin song editing and publishing management. |
| `lib/widgets/mini_player.dart` | Persistent bottom mini-player bar showing current song artwork, title, artist, play/pause, skip, and heart buttons. |
| `lib/widgets/desktop_sidebar.dart` | Desktop navigation sidebar. |
| `lib/widgets/mobile_bottom_nav.dart` | Mobile bottom navigation bar. |
| `lib/widgets/music_tile.dart` | Reusable song/album tile widget for grids and lists. |
| `lib/widgets/content_shelf.dart` | Horizontal scrolling content shelf for albums/songs. |
| `lib/widgets/favorite_button.dart` | Reusable heart favorite button widget with optimistic UI response. |
| `lib/widgets/song_actions_menu.dart` | Bottom sheet / popup menu for adding to playlist, downloading, or viewing album/artist. |
| `lib/widgets/glass_container.dart` | Frosted glassmorphism container using `blur` package. |

---

## 3. Database Management & PostgreSQL Schema

Snortify uses **Supabase** (PostgreSQL) as its backend database, secured with **Row Level Security (RLS)**.

### Core Database Tables (`supabase/user_data.sql`, `supabase/admin_setup.sql`)

1. **`artists`**:
   - `id` (UUID, Primary Key)
   - `name` (TEXT)
   - `image_url` (TEXT)
   - `bio` (TEXT)

2. **`albums`**:
   - `id` (UUID, Primary Key)
   - `title` (TEXT)
   - `artist_id` (UUID, references `artists`)
   - `cover_url` (TEXT)
   - `genre` (TEXT)
   - `release_year` (INTEGER)

3. **`songs`**:
   - `id` (UUID, Primary Key)
   - `title` (TEXT)
   - `album_id` (UUID, references `albums`)
   - `artist_id` (UUID, references `artists`)
   - `duration_seconds` (INTEGER)
   - `audio_url` (TEXT)
   - `track_number` (INTEGER)
   - `is_published` (BOOLEAN)

4. **`user_favorites`**:
   - `user_id` (UUID, references `auth.users`)
   - `song_id` (TEXT, references `songs`)
   - Primary Key: `(user_id, song_id)`
   - **RLS Policy**: Users can `SELECT`, `INSERT`, `DELETE` only their own rows (`auth.uid() = user_id`).

5. **`user_playback_state`**:
   - `user_id` (UUID, references `auth.users`, Primary Key)
   - `song_id` (TEXT)
   - `position_ms` (BIGINT)
   - `shuffle_enabled` (BOOLEAN)
   - `repeat_mode` (TEXT)
   - `queue_data` (JSONB holding `song_ids` and `current_index`)
   - `updated_at` (TIMESTAMPTZ)
   - **RLS Policy**: Users have full CRUD access (`ALL`) to their own state row (`auth.uid() = user_id`).

---

## 4. API Integration & External Services

Snortify integrates **3 distinct APIs/Services**:

### 1. Supabase REST / PostgreSQL Query API (`MusicRepository`)
- **Usage**: Fetches relational catalog data (albums, artists, songs, playlists), executes search queries (`ilike`), and syncs user favorites and playback state.
- **Implementation**: Utilizes `supabase_flutter` client (`Supabase.instance.client.from(...)`).

### 2. Supabase Storage API (`UploadSongScreen` & `MusicRepository`)
- **Usage**: Uploads audio files (`.mp3`) and cover art images (`.jpg`/`.png`) to Supabase Storage buckets, returning public public URLs (`getPublicUrl`) stored in the `songs.audio_url` and `albums.cover_url` columns.

### 3. LRCLIB Lyrics API (`LrcLibService`)
- **Usage**: Fetches synchronized (.lrc) and plain lyrics for any playing song from `https://lrclib.net/api`.
- **API Endpoints Used**:
  - `GET /api/get?track_name=...&artist_name=...&album_name=...&duration=...`
  - `GET /api/search?q=...`
- **Scoring & Matching Algorithm**: Because song titles and durations across catalogs often differ slightly, `LrcLibCandidate` calculates a **Confidence Score** (0.0 to 1.0) based on:
  - Track name fuzzy string similarity (`tSim * 0.45`)
  - Artist name similarity (`aSim * 0.35`)
  - Duration difference score (`dScore * 0.20`, rewarding differences $\le 4$ seconds)
  - Version penalty (subtracts `0.3` if live vs. studio versions mismatch).

---

## 5. Detailed Audio Playback Mechanics

### A. Mini Player (`lib/widgets/mini_player.dart`)
- Persistent bottom bar above navigation.
- Consumes `PlaybackProvider` to display current song title, artist name, and artwork (`ArtworkImage`).
- Provides instant play/pause toggle, skip next, and a heart favorite button.
- Tapping the container opens the immersive `FullscreenPlayer`.

### B. Full Screen Player (`lib/screens/fullscreen_player.dart`)
- Immersive modal screen featuring large album artwork with dynamic blur background (`blur` package).
- Interactive scrubbing slider (`Slider` widget bound to `PlaybackProvider.positionNotifier` and `duration`).
- Controls for shuffle, repeat loop mode, previous track, play/pause, next track, favorite heart, and a button to open `FullscreenLyricsScreen`.

### C. Background Audio & Foreground Service (`lib/services/audio_handler.dart`)
- Implements `BaseAudioHandler` from `audio_service` package, wrapping `just_audio`'s `AudioPlayer`.
- Configured in `lib/main.dart` with `AudioServiceConfig`:
  - `androidNotificationChannelId`: `'com.snortify.music.audio'`
  - `androidNotificationChannelName`: `'Music Playback'`
  - `androidNotificationOngoing`: `true`
  - `androidStopForegroundOnPause`: `true`
  - `androidNotificationIcon`: `'drawable/ic_stat_music_note'` (Monochrome white small icon solving Android foreground service crash).
- Stream bridges: Automatically syncs `audioPlayer.playbackEventStream` and `playerStateStream` into `audio_service`'s `playbackState` and `mediaItem` sinks.

### D. Lock Screen & Notification Controls
- Automatically exposed to Android MediaStyle notifications and iOS Lock Screen / Control Center via `audio_service`.
- Handles remote media commands (`play()`, `pause()`, `skipToNext()`, `skipToPrevious()`, `seek()`) coming from hardware headphone buttons, lock screen, or notification widgets.

---

## 6. Lyrics Fetching & Synchronized Display (`FullscreenLyricsScreen`)

- **Fetching**: When opened, `FullscreenLyricsScreen` calls `LrcLibService.fetchLyrics()` using the current song's title, artist name, album name, and duration in seconds.
- **Parsing**: If `syncedLyrics` are returned, it parses standard LRC format timestamps (`[mm:ss.xx] Line text`).
- **Synchronization**: As `PlaybackProvider` streams the audio position (`positionNotifier`), the screen automatically highlights the active lyric line matching the current timestamp and auto-scrolls the scroll controller to keep the active line centered.
- **Fallback**: If synchronized lyrics are unavailable or confidence is too low, it displays plain lyrics or shows an "Instrumental / No lyrics found" message.

---

## 7. Cloud State Persistence & Restoration

- **Checkpointing**: Every 12 seconds during playback (`Timer.periodic` in `PlaybackProvider`), if music is playing, `persistState()` upserts the current song ID, position in milliseconds, queue song IDs, shuffle mode, and repeat mode to the Supabase `user_playback_state` table.
- **Restoration**: On app startup or user sign-in, `restoreState()` fetches the saved state from Supabase, restores the queue, seeks to the exact position, and preloads the track without auto-playing, allowing users to pick up right where they left off across devices.

---

*This document contains all architectural, database, API, widget, and audio playback details needed to excel in your final exam review for Snortify!*
