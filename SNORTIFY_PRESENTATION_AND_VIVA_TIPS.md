# Snortify — Presentation Script, Architecture Diagram & Examiner Tips

> **Prepared for Final Exam Review & Viva Defense**  
> **Project Name**: Snortify (Flutter Music Streaming Application)

---

## 1. The 5-Minute Exam Presentation Script

If your professor or examiner asks you to demonstrate or explain your project in 5 minutes, follow this structured flow:

1. **Introduction (30 seconds)**:
   > *"Good morning/afternoon. Our project is **Snortify**, a production-grade, feature-rich music streaming application built using **Flutter** for cross-platform UI, **Supabase** (PostgreSQL with Row Level Security) for backend and user persistence, and **just_audio** paired with **audio_service** for robust audio playback and background/lock-screen controls."*

2. **Core Architecture & State Management (1 minute)**:
   > *"We implemented a clean architectural separation. State management is handled by **Provider** using two primary providers: `PlaybackProvider` for queue, shuffle, repeat, and audio position streaming, and `FavoritesProvider` for instant optimistic heart toggling. All database queries and remote API calls are encapsulated in a singleton `MusicRepository`."*

3. **Audio Engine & Background Playback (1 minute)**:
   > *"A major technical challenge we solved was robust background playback and foreground service stability. By integrating `audio_service` (`BaseAudioHandler`), the app communicates directly with native Android/iOS media sessions. We resolved the Android foreground service crash by configuring a dedicated monochrome notification icon (`ic_stat_music_note.png`). This enables full lock-screen and headphone control."*

4. **Cloud Persistence & LRCLIB Lyrics Integration (1 minute)**:
   > *"Snortify features seamless cross-device playback restoration. Every 12 seconds, `PlaybackProvider` checkpoints playback position and queue state to Supabase. Furthermore, we integrated the open-source **LRCLIB API**, featuring a custom fuzzy-matching and confidence-scoring algorithm that fetches and synchronizes `.lrc` timestamps in real time as the song plays."*

5. **Live Demo Highlights (1.5 minutes)**:
   - Show playing a track and opening the **Mini Player** & **Full Screen Player**.
   - Show locking the phone or minimizing the app to demonstrate **Background Playback & Lock Screen Controls**.
   - Show tapping the lyrics button to display **Real-time Synchronized Lyrics**.
   - Show toggling favorites and restarting the app to demonstrate **Cloud Playback State Restoration**.

---

## 2. System Architecture & Data Flow Diagram

```mermaid
graph TD
    UI[Flutter UI / Screens] -->|Reads / Dispatches| Prov[Provider State Management]
    Prov -->|Playback Control| AH[AppAudioHandler / AudioService]
    Prov -->|Database Queries / Mutations| Repo[MusicRepository]
    AH -->|Decodes & Plays| JA[just_audio / AudioPlayer]
    AH -->|OS Media Session| OS[Android / iOS Lock Screen & Notifications]
    Repo -->|REST / Postgres RLS| SB[(Supabase Database)]
    Repo -->|Storage API| S3[(Supabase Storage Bucket)]
    UI -->|Fetches Synced Lyrics| LRC[LRCLIB API]
```

---

## 3. Top 5 "Examiner Trap" Questions & Expert Answers

### Trap 1: *"Why did you use Supabase instead of Firebase or building your own Node.js backend?"*
* **Examiner's intent**: Testing your understanding of relational databases, BaaS (Backend-as-a-Service), and security.
* **Winning Answer**: *"Supabase provides a powerful PostgreSQL database with native relational querying (joins across artists, albums, and songs), robust Row Level Security (RLS) out of the box, and a generous free tier with auto-generated REST APIs. Building a custom Node.js backend would have required writing custom JWT authentication, migration scripts, and socket handlers from scratch, whereas Supabase allowed us to focus on application architecture and Flutter UI engineering while maintaining enterprise-grade database security."*

### Trap 2: *"How do you prevent memory leaks or audio stream buildup when navigating between screens?"*
* **Examiner's intent**: Testing your knowledge of Flutter lifecycle management and stream subscriptions.
* **Winning Answer**: *"We manage audio streams centrally in `PlaybackProvider` and `AppAudioHandler` as singletons across the application lifecycle rather than instantiating new audio players per screen. Stream subscriptions are stored in a `_subscriptions` list and can be disposed of or kept alive intentionally so background playback persists even when navigation routes change."*

### Trap 3: *"What happens if a user loses internet connection while streaming music?"*
* **Examiner's intent**: Testing edge cases, error handling, and offline resilience.
* **Winning Answer**: *"`just_audio` handles buffered audio streams natively. Once an audio chunk is loaded into buffer or downloaded via `DownloadService`, playback continues uninterrupted. For database operations like favorites toggling or state saving, `MusicRepository` and providers catch network exceptions gracefully and perform optimistic rollbacks so the UI never crashes or locks up."*

### Trap 4: *"How does Row Level Security (RLS) work for user favorites and playback state?"*
* **Examiner's intent**: Checking database security comprehension.
* **Winning Answer**: *"RLS policies enforce security at the database row level rather than the application level. For instance, on the `user_favorites` table, we defined a policy: `USING (auth.uid() = user_id)`. Even if an attacker intercepts the Supabase API request, PostgreSQL blocks any query attempting to read or write rows belonging to another user ID."*

### Trap 5: *"Explain how your LRCLIB confidence scoring algorithm works."*
* **Examiner's intent**: Checking algorithmic logic and API integration robustness.
* **Winning Answer**: *"When fetching lyrics from LRCLIB, metadata like track titles and artist names can have slight discrepancies (e.g. featuring credits or punctuation). Our `LrcLibCandidate` calculates a weighted confidence score combining track name similarity (45%), artist name similarity (35%), duration proximity within 4 seconds (20%), and applies a version penalty if studio vs. live versions mismatch. This ensures the app always picks the most accurate lyrics file."*

---

## 4. Future Roadmap & Scalability Ideas
If the examiner asks: *"What would you add to make this app ready for commercial production?"*, mention these professional enhancements:
1. **Equalizer & Audio Effects**: Integrating `just_audio` equalizer presets (Bass boost, Vocal booster, Acoustic).
2. **Offline Encrypted Cache**: Using SQLite (Drift / Isar) combined with `DownloadService` for fully encrypted offline music playback.
3. **Collaborative Playlists**: Real-time playlist editing using Supabase Realtime Postgres Changes.
4. **Social Sharing**: Generating shareable song cards with dynamic links.

---
*You are now fully prepared to ace your final exam review and viva defense! Good luck!*
