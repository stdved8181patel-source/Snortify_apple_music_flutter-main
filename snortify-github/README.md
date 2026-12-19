<div align="center">
  <img src="docs/images/snortify-banner.png" alt="Snortify — Kisi ke dil tak pahunchne ke liye, achha khana aur achha gaana zaroori hai" width="100%" />
  <br />
  <h1>Snortify</h1>
  <p><strong>“Kisi ke dil tak pahunchne ke liye, achha khana aur achha gaana zaroori hai.” ❤️</strong></p>
  <p><em>Feel the Music. Your Way.</em></p>
  <p>A cross-platform music streaming and playback application built with Flutter and Supabase.</p>
  <p>
    <img src="https://img.shields.io/badge/Flutter-Dart-02569B?logo=flutter&logoColor=white" alt="Flutter" />
    <img src="https://img.shields.io/badge/Backend-Supabase-3FCF8E?logo=supabase&logoColor=white" alt="Supabase" />
    <img src="https://img.shields.io/badge/Audio-just__audio-purple" alt="just_audio" />
    <img src="https://img.shields.io/badge/Platform-Android%20%7C%20iOS%20%7C%20Desktop-lightgrey" alt="Platforms" />
  </p>
</div>

---

## About

**Snortify** is a modern music player inspired by the listening experience of popular music streaming platforms. It combines a clean, artwork-focused interface with cloud-powered music catalogues, personal libraries, persistent playback, and offline listening.

The application is developed in **Flutter (Dart)** and uses **Supabase** for authentication, PostgreSQL data, and media storage. Its audio layer is built around `just_audio` and `audio_service`, allowing playback controls to remain available beyond the app screen.

## Features

- **Music discovery** – Listen Now, Browse, new releases, genres, featured albums, and curated shelves.
- **Search** – Find songs, albums, and artists from the music catalogue.
- **Full music player** – Play, pause, seek, skip tracks, and view album artwork.
- **Queue controls** – Manage the listening queue with shuffle and repeat modes.
- **Background playback** – Continue listening while using other apps, with operating-system media controls where supported.
- **Mini player** – Keep playback controls accessible while navigating the app.
- **Personal library** – Save favourite tracks and browse playlists, artists, and downloaded music.
- **Offline downloads** – Download supported tracks to local app storage and play the local copy when available.
- **Lyrics** – Retrieve available plain or time-synchronised lyrics through the LRCLIB API.
- **User accounts** – Sign in and create accounts using Supabase Authentication.
- **Admin catalogue tools** – Upload and manage music catalogue content, including track metadata and artwork.
- **Responsive interface** – Dedicated mobile navigation and desktop-oriented layout elements.

## Tech Stack

| Area | Technology | Purpose |
|---|---|---|
| Application | Flutter, Dart | Cross-platform UI and app logic |
| State management | Provider | Shared playback and favourites state |
| Backend | Supabase | Authentication, database access, and storage |
| Database | PostgreSQL | Songs, albums, artists, playlists, and user data |
| Audio playback | just_audio | Audio playback, seeking, and player streams |
| Background audio | audio_service, audio_session | Media notifications, system controls, and audio session handling |
| Lyrics | LRCLIB API | Lyrics lookup, including synced lyrics when available |
| Local files | path_provider | App-specific download storage |
| Networking | http | HTTP requests to external services |

## Architecture Overview

Snortify is organised into a small set of layers to keep UI, state, data access, and platform services separate.

```text
lib/
├── main.dart                  # App setup and service initialization
├── models/                    # Song, album, artist, and playlist models
├── providers/                 # Playback and favourites state
├── repository/                # Supabase data access
├── screens/                   # App screens and navigation
│   ├── admin/                 # Catalogue management screens
│   └── tabs/                  # Main navigation tabs
├── services/                  # Audio, downloads, and lyrics services
├── theme/                     # App theme
└── widgets/                   # Reusable UI components

supabase/                      # SQL setup and database scripts
assets/                        # App icon, featured art, and music artwork
```

### How playback is organised

- `PlaybackProvider` manages the active song, queue, playback position, shuffle/repeat settings, and playback state.
- `AppAudioHandler` connects the audio player to the platform media session and system playback controls.
- `FavoritesProvider` manages the user's saved tracks and synchronises favourite state with the backend.
- `MusicRepository` centralises Supabase queries for catalogue and user data.
- `DownloadService` manages downloaded audio files and their local metadata.
- `LrcLibService` searches for matching lyrics and prefers synced lyrics when a sufficiently close match is available.

## Getting Started

### Prerequisites

Install the following before running the project:

- [Flutter SDK](https://docs.flutter.dev/get-started/install) compatible with the Dart SDK constraint in `pubspec.yaml`
- Android Studio and/or Xcode for mobile builds
- A [Supabase](https://supabase.com/) project

### 1. Clone the repository

```bash
git clone https://github.com/YOUR_USERNAME/YOUR_REPOSITORY.git
cd YOUR_REPOSITORY
```

Replace the repository URL and folder name with your GitHub repository details.

### 2. Install dependencies

```bash
flutter pub get
```

### 3. Configure Supabase

Create a Supabase project, then configure the project URL and **publishable (client-side) key** used by the Flutter application in `lib/main.dart` (or move them to your preferred build-time configuration before publishing).

Do not put a Supabase `service_role` key or any other server secret in the Flutter application. The client-side key must be paired with correctly configured **Row Level Security (RLS)** policies.

### 4. Set up the database and storage

The `supabase/` directory contains SQL scripts and setup notes for the app's database features. Review and run the relevant scripts in the Supabase SQL Editor in the order described by the accompanying setup instructions. Configure the storage buckets and access policies required for uploaded audio and artwork.

The application expects catalogue data such as songs, albums, and artists, along with user-related data for favourites and playback state. Admin features also depend on the corresponding database setup and permissions.

### 5. Run the application

```bash
flutter run
```

To see available devices:

```bash
flutter devices
```

## Project Artwork

The repository includes bundled featured, album, artist, playlist, and song artwork under `assets/`. The header banner at `docs/images/snortify-banner.png` is a promotional illustration created for the project README; it is not a captured application screenshot. The original showcase artwork is also retained at `docs/images/snortify-showcase.png`.

For a more complete GitHub presentation, add real screenshots from a running build in a folder such as `docs/screenshots/` and embed them here. Suggested screens:

- Home / Listen Now
- Browse and Search
- Full-screen player
- Lyrics view
- Library and downloads
- Desktop layout

## Notes

- Lyrics availability and synchronisation depend on LRCLIB having a suitable match for the track. Some tracks may only return plain lyrics or no lyrics.
- Offline playback is available for tracks that have been successfully downloaded and whose local files remain available.
- Some features require a correctly configured Supabase project, database schema, storage buckets, and access policies.
- This repository is a software project; it does not include rights to distribute copyrighted music or artwork. Use media you own or are authorised to use.

## Contributing

Contributions, bug reports, and suggestions are welcome. If you plan to contribute:

1. Fork the repository.
2. Create a feature branch (`git checkout -b feature/your-feature`).
3. Commit your changes (`git commit -m "Add your feature"`).
4. Push the branch and open a pull request.

## License

No license file is currently included in this project. Unless a license is added, all rights remain with the copyright holder and reuse should not be assumed.

---

<div align="center">
  <strong>Snortify</strong> · Built with Flutter and a love for music.
</div>
