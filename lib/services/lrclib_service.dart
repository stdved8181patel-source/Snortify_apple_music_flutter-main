import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class LrcLibCandidate {
  final int id;
  final String trackName;
  final String artistName;
  final String albumName;
  final double duration;
  final bool instrumental;
  final String? syncedLyrics;
  final String? plainLyrics;
  final double confidenceScore;

  LrcLibCandidate({
    required this.id,
    required this.trackName,
    required this.artistName,
    required this.albumName,
    required this.duration,
    required this.instrumental,
    this.syncedLyrics,
    this.plainLyrics,
    required this.confidenceScore,
  });

  factory LrcLibCandidate.fromJson(
    Map<String, dynamic> json, {
    String? targetTrack,
    String? targetArtist,
    int? targetDuration,
  }) {
    final track = json['trackName'] ?? '';
    final artist = json['artistName'] ?? '';
    final album = json['albumName'] ?? '';
    final dur = (json['duration'] as num?)?.toDouble() ?? 0.0;

    double score = 0.8; // default score if no targets provided
    if (targetTrack != null && targetArtist != null && targetDuration != null) {
      final tSim = _stringSimilarity(track, targetTrack);
      final aSim = _stringSimilarity(artist, targetArtist);
      final dDiff = (dur - targetDuration).abs();
      final dScore = (dDiff <= 4.0)
          ? 1.0
          : max(0.0, 1.0 - (dDiff - 4.0) / 16.0);

      // Version compatibility penalty (live vs studio, remix vs original)
      final targetLower = targetTrack.toLowerCase();
      final candLower = track.toLowerCase();
      bool targetIsLive = targetLower.contains('live') || targetLower.contains('acoustic');
      bool candIsLive = candLower.contains('live') || candLower.contains('acoustic');
      double versionPenalty = (targetIsLive != candIsLive) ? 0.3 : 0.0;

      score = (tSim * 0.45) + (aSim * 0.35) + (dScore * 0.20) - versionPenalty;
      score = score.clamp(0.0, 1.0);
    }

    return LrcLibCandidate(
      id: json['id'] ?? 0,
      trackName: track,
      artistName: artist,
      albumName: album,
      duration: dur,
      instrumental: json['instrumental'] == true,
      syncedLyrics: json['syncedLyrics'],
      plainLyrics: json['plainLyrics'],
      confidenceScore: score,
    );
  }

  static double _stringSimilarity(String a, String b) {
    final s1 = a.toLowerCase().replaceAll(RegExp(r'[^\w\s]'), '').trim();
    final s2 = b.toLowerCase().replaceAll(RegExp(r'[^\w\s]'), '').trim();
    if (s1 == s2) return 1.0;
    if (s1.contains(s2) || s2.contains(s1)) return 0.85;

    final words1 = s1.split(RegExp(r'\s+')).toSet();
    final words2 = s2.split(RegExp(r'\s+')).toSet();
    if (words1.isEmpty || words2.isEmpty) return 0.0;

    final intersection = words1.intersection(words2).length;
    final union = words1.union(words2).length;
    return intersection / union;
  }
}

class LrcLibResult {
  final String? syncedLyrics;
  final String? plainLyrics;
  final String trackName;
  final String artistName;
  final double duration;
  final bool instrumental;
  final double confidenceScore;

  LrcLibResult({
    this.syncedLyrics,
    this.plainLyrics,
    required this.trackName,
    required this.artistName,
    required this.duration,
    required this.instrumental,
    required this.confidenceScore,
  });
}

class LrcLibService {
  static const String _baseUrl = 'https://lrclib.net/api';
  static const Map<String, String> _headers = {
    'User-Agent': 'Snortify/1.0 (https://github.com/GarpCodes/apple_music; contact@snortify.music)',
  };

  /// Fetches candidates matching track name and artist from LRCLIB, scored by confidence.
  static Future<List<LrcLibCandidate>> searchCandidates({
    required String trackName,
    required String artistName,
    String? albumName,
    required int durationSeconds,
  }) async {
    final candidates = <LrcLibCandidate>[];
    try {
      // 1. Try exact get endpoint first
      final getUri = Uri.parse('$_baseUrl/get').replace(
        queryParameters: {
          'track_name': trackName.trim(),
          'artist_name': artistName.trim(),
          if (albumName != null && albumName.trim().isNotEmpty)
            'album_name': albumName.trim(),
          'duration': durationSeconds.toString(),
        },
      );

      debugPrint('LrcLibService: GET $getUri');
      final getResponse = await http.get(getUri, headers: _headers);
      if (getResponse.statusCode == 200) {
        final data = jsonDecode(getResponse.body);
        if (data is Map<String, dynamic>) {
          candidates.add(
            LrcLibCandidate.fromJson(
              data,
              targetTrack: trackName,
              targetArtist: artistName,
              targetDuration: durationSeconds,
            ),
          );
        }
      }

      // 2. Also query search endpoint for broader candidates (featured artists, alternative spellings)
      final query = '$artistName $trackName';
      final searchUri = Uri.parse('$_baseUrl/search').replace(
        queryParameters: {'q': query},
      );

      debugPrint('LrcLibService: SEARCH $searchUri');
      final searchResponse = await http.get(searchUri, headers: _headers);
      if (searchResponse.statusCode == 200) {
        final List<dynamic> list = jsonDecode(searchResponse.body);
        for (final item in list) {
          if (item is Map<String, dynamic>) {
            final cand = LrcLibCandidate.fromJson(
              item,
              targetTrack: trackName,
              targetArtist: artistName,
              targetDuration: durationSeconds,
            );
            // Avoid exact ID duplicates
            if (!candidates.any((existing) => existing.id == cand.id)) {
              candidates.add(cand);
            }
          }
        }
      }

      // Sort candidates by confidence score descending
      candidates.sort((a, b) => b.confidenceScore.compareTo(a.confidenceScore));
    } catch (e) {
      debugPrint('LrcLibService searchCandidates error: $e');
    }
    return candidates;
  }

  /// Fetches the best matching synchronized or plain lyrics.
  static Future<LrcLibResult?> fetchLyrics({
    required String trackName,
    required String artistName,
    String? albumName,
    required int durationSeconds,
  }) async {
    try {
      final candidates = await searchCandidates(
        trackName: trackName,
        artistName: artistName,
        albumName: albumName,
        durationSeconds: durationSeconds,
      );

      if (candidates.isEmpty) return null;

      // Prefer highest scoring candidate that has synced lyrics
      LrcLibCandidate? best = candidates.firstWhere(
        (c) => c.syncedLyrics != null && c.syncedLyrics!.trim().isNotEmpty && c.confidenceScore >= 0.5,
        orElse: () => candidates.first,
      );

      if (best.confidenceScore < 0.45) {
        debugPrint('LrcLibService: Best candidate confidence (${best.confidenceScore}) too low.');
        return null;
      }

      return LrcLibResult(
        syncedLyrics: best.syncedLyrics,
        plainLyrics: best.plainLyrics,
        trackName: best.trackName,
        artistName: best.artistName,
        duration: best.duration,
        instrumental: best.instrumental,
        confidenceScore: best.confidenceScore,
      );
    } catch (e) {
      debugPrint('LrcLibService fetchLyrics error: $e');
    }
    return null;
  }
}
