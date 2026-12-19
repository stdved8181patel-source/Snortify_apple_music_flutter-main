import 'package:supabase_flutter/supabase_flutter.dart';

class StorageHelper {
  // Utility to transform storage path to public URL
  static String getPublicUrl(String? path, String bucket, String placeholder) {
    if (path == null || path.isEmpty) return placeholder;
    if (path.startsWith('http')) return path; // Already an absolute URL

    return Supabase.instance.client.storage.from(bucket).getPublicUrl(path);
  }
}

class Artist {
  final String id;
  final String name;
  final String heroImageUrl;
  final String? assetPath;

  Artist({required this.id, required this.name, required this.heroImageUrl, this.assetPath});

  factory Artist.fromJson(Map<String, dynamic> json) {
    final raw = json['hero_image_url'];
    final id = json['id'] ?? 'artist';

    String url = 'https://picsum.photos/seed/artist-$id/800/800';
    String? asset;
    if (raw == null || raw.isEmpty || raw == 'https://picsum.photos/600/600') {
      asset = 'assets/artists/artist0${(id.hashCode.abs() % 8) + 1}.jpg';
    } else if (raw.startsWith('http')) {
      url = raw;
    } else {
      url = StorageHelper.getPublicUrl(raw, 'artist-images', url);
    }

    return Artist(
      id: id,
      name: json['name'] ?? 'Unknown Artist',
      heroImageUrl: url,
      assetPath: asset,
    );
  }
}

class Album {
  final String id;
  final String title;
  final String coverUrl;
  final String? assetPath;
  final String? genre;
  final int? releaseYear;
  final Artist? artist;

  Album({
    required this.id,
    required this.title,
    required this.coverUrl,
    this.assetPath,
    this.genre,
    this.releaseYear,
    this.artist,
  });

  factory Album.fromJson(Map<String, dynamic> json) {
    // PostgREST returns a to-one embed as a map and a to-many embed as a list.
    final nestedArtist = json['artists'];

    // release_year may come back as an int or, from some clients, a string.
    final rawYear = json['release_year'];
    int? year;
    if (rawYear is int) {
      year = rawYear;
    } else if (rawYear is String) {
      year = int.tryParse(rawYear);
    }

    final rawCover = json['cover_url'];
    final id = json['id'] ?? 'album';

    String url = 'https://picsum.photos/seed/$id/800/800';
    String? assetPath;
    if (rawCover == null || rawCover.isEmpty || rawCover == 'https://picsum.photos/600/600') {
      assetPath = 'assets/albums/album0${(id.hashCode.abs() % 8) + 1}.jpg';
    } else if (rawCover.startsWith('http')) {
      url = rawCover;
    } else {
      url = StorageHelper.getPublicUrl(rawCover, 'album-covers', url);
    }

    return Album(
      id: id,
      title: json['title'] ?? 'Untitled Album',
      coverUrl: url,
      assetPath: assetPath,
      genre: json['genre'] as String?,
      releaseYear: year,
      artist: nestedArtist is Map
          ? Artist.fromJson(Map<String, dynamic>.from(nestedArtist))
          : null,
    );
  }
}

class Song {
  final String id;
  final String title;
  final String audioUrl;
  final String? coverUrl;
  final String? assetPath;
  final String? artistName;

  /// Track length in seconds as stored in `songs.duration_seconds`.
  final int? durationSeconds;

  /// The album this track belongs to, populated by queries that embed it.
  final Album? album;

  final bool isPublished;

  /// Whether the row actually carried an `is_published` value.
  final bool hasPublishingColumn;

  final String? createdBy;

  /// Bucket-relative path of the audio object, e.g. `songs/<uuid>/audio.mp3`.
  final String? audioPath;

  /// Bucket-relative path of the cover art.
  final String? coverPath;

  Song({
    required this.id,
    required this.title,
    required this.audioUrl,
    this.coverUrl,
    this.assetPath,
    this.artistName,
    this.durationSeconds,
    this.album,
    this.isPublished = false,
    this.hasPublishingColumn = false,
    this.createdBy,
    this.audioPath,
    this.coverPath,
  });

  /// The track this song came from, as shown next to a queue row.
  String? get albumTitle => album?.title;

  /// "3:08" — falls back to an em dash when the length is unknown.
  String get durationLabel {
    final seconds = durationSeconds;
    if (seconds == null || seconds <= 0) return '--:--';
    final minutes = seconds ~/ 60;
    final remainder = seconds % 60;
    return '$minutes:${remainder.toString().padLeft(2, '0')}';
  }

  factory Song.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic>? albumJson;
    String? cover;
    final nestedAlbum = json['albums'];
    if (nestedAlbum is Map) {
      albumJson = Map<String, dynamic>.from(nestedAlbum);
      cover = nestedAlbum['cover_url'];
    } else if (nestedAlbum is List && nestedAlbum.isNotEmpty) {
      final first = nestedAlbum.first;
      if (first is Map) {
        albumJson = Map<String, dynamic>.from(first);
        cover = first['cover_url'];
      }
    }

    if (cover == null && json['cover_url'] != null) {
      cover = json['cover_url'];
    }

    String? artist;
    if (json['artists'] != null && json['artists']['name'] != null) {
      artist = json['artists']['name'];
    } else if (json['albums'] != null &&
        json['albums']['artists'] != null &&
        json['albums']['artists']['name'] != null) {
      artist = json['albums']['artists']['name'];
    } else if (json['artist_name'] != null) {
      artist = json['artist_name'];
    }

    final rawDuration = json['duration_seconds'];
    int? durationSeconds;
    if (rawDuration is int) {
      durationSeconds = rawDuration;
    } else if (rawDuration is num) {
      durationSeconds = rawDuration.toInt();
    } else if (rawDuration is String) {
      durationSeconds = int.tryParse(rawDuration);
    }

    final songId = json['id'] ?? 'song';

    String url = 'https://picsum.photos/seed/$songId/800/800';
    String? resolvedAsset;
    if (cover == null || cover.isEmpty || cover == 'https://picsum.photos/600/600') {
      resolvedAsset = 'assets/songs/song0${(songId.hashCode.abs() % 8) + 1}.jpg';
    } else if (cover.startsWith('http')) {
      url = cover;
    } else {
      url = StorageHelper.getPublicUrl(cover, 'album-covers', url);
    }

    return Song(
      id: songId,
      title: json['title'] ?? 'Untitled Track',
      audioUrl: StorageHelper.getPublicUrl(
        json['audio_url'],
        'audio-files',
        '',
      ),
      coverUrl: url,
      assetPath: resolvedAsset,
      artistName: artist ?? 'Unknown Artist',
      durationSeconds: durationSeconds,
      album: albumJson != null && albumJson['title'] != null
          ? Album.fromJson(albumJson)
          : null,
      isPublished: json['is_published'] == true,
      hasPublishingColumn: json.containsKey('is_published'),
      createdBy: json['created_by']?.toString(),
      audioPath: json['audio_path']?.toString(),
      coverPath: json['cover_path']?.toString(),
    );
  }
}

class Playlist {
  final String id;
  final String title;
  final String coverUrl;
  final String? assetPath;

  Playlist({required this.id, required this.title, required this.coverUrl, this.assetPath});

  factory Playlist.fromJson(Map<String, dynamic> json) {
    final rawCover = json['cover_url'];
    final id = json['id'] ?? 'playlist';

    final playlistAssets = [
      'assets/playlists/chill.jpg',
      'assets/playlists/favourites.webp',
      'assets/playlists/international.webp',
      'assets/playlists/linkinpark.jpeg',
      'assets/playlists/metal.jpg',
    ];

    String url = 'https://picsum.photos/seed/playlist-$id/800/800';
    String? assetPath;
    if (rawCover == null || rawCover.isEmpty || rawCover == 'https://picsum.photos/600/600') {
      assetPath = playlistAssets[id.hashCode.abs() % playlistAssets.length];
    } else if (rawCover.startsWith('http')) {
      url = rawCover;
    } else {
      url = StorageHelper.getPublicUrl(rawCover, 'album-covers', url);
    }

    return Playlist(
      id: id,
      title: json['title'] ?? 'Untitled Playlist',
      coverUrl: url,
      assetPath: assetPath,
    );
  }
}

class LyricLine {
  final int timestampMs; // -1 if plain text
  final String text;

  LyricLine({required this.timestampMs, required this.text});
}

class WordTiming {
  final String word;
  final double start;
  final double end;

  WordTiming({required this.word, required this.start, required this.end});

  factory WordTiming.fromJson(Map<String, dynamic> json) => WordTiming(
        word: json['word'] ?? '',
        start: (json['start'] as num?)?.toDouble() ?? 0.0,
        end: (json['end'] as num?)?.toDouble() ?? 0.0,
      );

  Map<String, dynamic> toJson() => {'word': word, 'start': start, 'end': end};
}

class SongLyrics {
  final String songId;
  final String lyricsText;
  final String lyricsType; // 'plain', 'synchronized', 'whisperx'
  final List<LyricLine> lines;
  final List<WordTiming>? wordTimings;
  final String lyricsSource; // 'lrclib', 'whisperx', 'manual', 'lrc_file'
  final String syncStatus; // 'synchronized', 'needs_review', 'pending_alignment', 'failed', 'plain'
  final double? alignmentConfidence;

  SongLyrics({
    required this.songId,
    required this.lyricsText,
    required this.lyricsType,
    this.wordTimings,
    this.lyricsSource = 'manual',
    this.syncStatus = 'synchronized',
    this.alignmentConfidence,
  }) : lines = parseLyrics(lyricsText, lyricsType);

  factory SongLyrics.fromJson(Map<String, dynamic> json) {
    final text = json['lyrics_text'] ?? '';
    final type = json['lyrics_type'] ?? 'plain';
    List<WordTiming>? timings;
    if (json['word_timings'] is List) {
      timings = (json['word_timings'] as List)
          .whereType<Map<String, dynamic>>()
          .map(WordTiming.fromJson)
          .toList();
    }
    return SongLyrics(
      songId: json['song_id'] ?? '',
      lyricsText: text,
      lyricsType: type,
      wordTimings: timings,
      lyricsSource: json['lyrics_source'] ?? 'manual',
      syncStatus: json['sync_status'] ?? 'synchronized',
      alignmentConfidence: (json['alignment_confidence'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() => {
        'song_id': songId,
        'lyrics_text': lyricsText,
        'lyrics_type': lyricsType,
        if (wordTimings != null)
          'word_timings': wordTimings!.map((w) => w.toJson()).toList(),
        'lyrics_source': lyricsSource,
        'sync_status': syncStatus,
        if (alignmentConfidence != null)
          'alignment_confidence': alignmentConfidence,
      };

  static List<LyricLine> parseLyrics(String text, String type, {int offsetMs = 0}) => _parseLrcText(text, offsetMs: offsetMs);

  static List<LyricLine> _parseLrcText(String text, {int offsetMs = 0}) {
    if (text.trim().isEmpty) return [];
    final lines = <LyricLine>[];
    final rawLines = text.split('\n');

    // Matches [mm:ss.xx], [mm:ss:xx], [mm:ss], [m:ss.xx]
    final regex = RegExp(r'\[(\d+):(\d+)(?:[\.:](\d+))?\]');
    // Matches metadata tags like [ar:Artist], [ti:Title], [offset:150]
    final metaRegex = RegExp(r'^\[(ar|ti|al|au|length|by|offset):(.*)\]$', caseSensitive: false);

    int globalOffset = offsetMs;

    for (final rawLine in rawLines) {
      final trimmedRaw = rawLine.trim();
      if (trimmedRaw.isEmpty) continue;

      final metaMatch = metaRegex.firstMatch(trimmedRaw);
      if (metaMatch != null) {
        final key = metaMatch.group(1)?.toLowerCase();
        final val = metaMatch.group(2)?.trim();
        if (key == 'offset' && val != null) {
          globalOffset += (int.tryParse(val) ?? 0);
        }
        continue;
      }

      final matches = regex.allMatches(rawLine).toList();
      if (matches.isNotEmpty) {
        final lastMatch = matches.last;
        final lineText = rawLine.substring(lastMatch.end).trim();

        for (final match in matches) {
          final minutes = int.tryParse(match.group(1) ?? '0') ?? 0;
          final seconds = int.tryParse(match.group(2) ?? '0') ?? 0;
          final fractionStr = match.group(3) ?? '0';

          int millis = 0;
          if (fractionStr.isNotEmpty) {
            if (fractionStr.length == 2) {
              millis = (int.tryParse(fractionStr) ?? 0) * 10;
            } else if (fractionStr.length == 1) {
              millis = (int.tryParse(fractionStr) ?? 0) * 100;
            } else {
              millis = int.tryParse(fractionStr.substring(0, 3).padRight(3, '0')) ?? 0;
            }
          }

          final totalMs = (minutes * 60 + seconds) * 1000 + millis + globalOffset;
          if (lineText.isNotEmpty) {
            lines.add(LyricLine(timestampMs: totalMs >= 0 ? totalMs : 0, text: lineText));
          }
        }
      } else {
        lines.add(LyricLine(timestampMs: -1, text: trimmedRaw));
      }
    }

    if (lines.any((l) => l.timestampMs >= 0)) {
      lines.sort((a, b) {
        if (a.timestampMs < 0) return 1;
        if (b.timestampMs < 0) return -1;
        return a.timestampMs.compareTo(b.timestampMs);
      });
    }

    return lines;
  }
}
