import 'dart:io';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;
import 'package:snortify/models/music_models.dart';
import 'package:snortify/repository/music_repository.dart';

enum DownloadStatus { notDownloaded, downloading, downloaded, failed }

class DownloadedSongInfo {
  final String songId;
  final String title;
  final String artistName;
  final String? coverUrl;
  final String? assetPath;
  final String audioUrl;
  final String localPath;
  final int fileSize;
  final DateTime downloadedAt;
  final String? lyricsText;
  final String? lyricsType;

  DownloadedSongInfo({
    required this.songId,
    required this.title,
    required this.artistName,
    this.coverUrl,
    this.assetPath,
    required this.audioUrl,
    required this.localPath,
    required this.fileSize,
    required this.downloadedAt,
    this.lyricsText,
    this.lyricsType,
  });

  Map<String, dynamic> toJson() => {
        'songId': songId,
        'title': title,
        'artistName': artistName,
        'coverUrl': coverUrl,
        'assetPath': assetPath,
        'audioUrl': audioUrl,
        'localPath': localPath,
        'fileSize': fileSize,
        'downloadedAt': downloadedAt.toIso8601String(),
        'lyricsText': lyricsText,
        'lyricsType': lyricsType,
      };

  factory DownloadedSongInfo.fromJson(Map<String, dynamic> json) =>
      DownloadedSongInfo(
        songId: json['songId'] ?? '',
        title: json['title'] ?? 'Unknown',
        artistName: json['artistName'] ?? 'Unknown Artist',
        coverUrl: json['coverUrl'],
        assetPath: json['assetPath'],
        audioUrl: json['audioUrl'] ?? '',
        localPath: json['localPath'] ?? '',
        fileSize: json['fileSize'] ?? 0,
        downloadedAt: json['downloadedAt'] != null
            ? DateTime.tryParse(json['downloadedAt']) ?? DateTime.now()
            : DateTime.now(),
        lyricsText: json['lyricsText'],
        lyricsType: json['lyricsType'],
      );

  String get formattedSize {
    if (fileSize < 1024 * 1024) {
      return '${(fileSize / 1024).toStringAsFixed(1)} KB';
    }
    return '${(fileSize / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

class DownloadService extends ChangeNotifier {
  static final DownloadService instance = DownloadService._internal();
  factory DownloadService() => instance;
  DownloadService._internal();

  Directory? _downloadsDir;
  final Map<String, DownloadedSongInfo> _downloadedSongs = {};
  final Map<String, DownloadStatus> _statuses = {};
  final Map<String, double> _progress = {};

  bool _isInitialized = false;

  bool get isInitialized => _isInitialized;

  Future<void> init() async {
    if (_isInitialized) return;
    try {
      final docDir = await getApplicationDocumentsDirectory();
      _downloadsDir = Directory('${docDir.path}/SnortifyDownloads');
      if (!await _downloadsDir!.exists()) {
        await _downloadsDir!.create(recursive: true);
      }

      await _loadMetadata();
      _isInitialized = true;
      notifyListeners();
    } catch (e) {
      debugPrint('DownloadService init error: $e');
    }
  }

  /// Exact Android storage directory being used
  String? get downloadsDirectoryPath => _downloadsDir?.path;

  Future<void> _loadMetadata() async {
    if (_downloadsDir == null) return;
    try {
      final metaFile = File('${_downloadsDir!.path}/download_metadata.json');
      if (await metaFile.exists()) {
        final content = await metaFile.readAsString();
        final List<dynamic> list = jsonDecode(content);
        for (final item in list) {
          if (item is Map<String, dynamic>) {
            final info = DownloadedSongInfo.fromJson(item);
            // Verify file actually exists and has non-zero size
            final file = File(info.localPath);
            if (file.existsSync() && file.lengthSync() > 0) {
              _downloadedSongs[info.songId] = info;
              _statuses[info.songId] = DownloadStatus.downloaded;
            }
          }
        }
        await _saveMetadata();
      }
    } catch (e) {
      debugPrint('DownloadService load metadata error: $e');
    }
  }

  Future<void> _saveMetadata() async {
    if (_downloadsDir == null) return;
    try {
      final metaFile = File('${_downloadsDir!.path}/download_metadata.json');
      final list = _downloadedSongs.values.map((s) => s.toJson()).toList();
      await metaFile.writeAsString(jsonEncode(list));
    } catch (e) {
      debugPrint('DownloadService save metadata error: $e');
    }
  }

  DownloadStatus getStatus(String songId) {
    return _statuses[songId] ?? DownloadStatus.notDownloaded;
  }

  double getProgress(String songId) {
    return _progress[songId] ?? 0.0;
  }

  String? getLocalPath(String songId) {
    final info = _downloadedSongs[songId];
    if (info != null) {
      final file = File(info.localPath);
      if (file.existsSync() && file.lengthSync() > 0) {
        return info.localPath;
      }
    }
    return null;
  }

  List<DownloadedSongInfo> getDownloadedSongs() {
    return _downloadedSongs.values.toList()
      ..sort((a, b) => b.downloadedAt.compareTo(a.downloadedAt));
  }

  int getTotalStorageBytes() {
    int total = 0;
    for (final song in _downloadedSongs.values) {
      total += song.fileSize;
    }
    return total;
  }

  String getFormattedTotalStorage() {
    final bytes = getTotalStorageBytes();
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  Future<void> downloadSong(Song song, {Function(double)? onProgress}) async {
    if (!_isInitialized) await init();
    if (song.audioUrl.isEmpty || _downloadsDir == null) return;

    _statuses[song.id] = DownloadStatus.downloading;
    _progress[song.id] = 0.0;
    notifyListeners();

    try {
      final safeTitle = song.title.replaceAll(RegExp(r'[^\w\s]+'), '').trim();
      final localFilePath = '${_downloadsDir!.path}/${song.id}_$safeTitle.mp3';
      final file = File(localFilePath);

      // Perform download via HTTP
      final request = http.Request('GET', Uri.parse(song.audioUrl));
      final response = await http.Client().send(request);

      if (response.statusCode != 200) {
        throw Exception('Server returned status code ${response.statusCode}');
      }

      final contentLength = response.contentLength ?? 0;
      int receivedBytes = 0;
      final sink = file.openWrite();

      await for (final chunk in response.stream) {
        sink.add(chunk);
        receivedBytes += chunk.length;
        if (contentLength > 0) {
          final p = (receivedBytes / contentLength).clamp(0.0, 1.0);
          _progress[song.id] = p;
          onProgress?.call(p);
          notifyListeners();
        }
      }
      await sink.flush();
      await sink.close();

      // Verify file exists and has non-zero size
      if (!file.existsSync() || file.lengthSync() == 0) {
        throw Exception('Downloaded file is missing or empty');
      }

      final fileSize = file.lengthSync();

      String? lyricsText;
      String? lyricsType;
      try {
        final lyricObj = await MusicRepository().fetchLyrics(song.id);
        if (lyricObj != null) {
          lyricsText = lyricObj.lyricsText;
          lyricsType = lyricObj.lyricsType;
        }
      } catch (_) {}

      final info = DownloadedSongInfo(
        songId: song.id,
        title: song.title,
        artistName: song.artistName ?? 'Unknown Artist',
        coverUrl: song.coverUrl,
        assetPath: song.assetPath,
        audioUrl: song.audioUrl,
        localPath: localFilePath,
        fileSize: fileSize,
        downloadedAt: DateTime.now(),
        lyricsText: lyricsText,
        lyricsType: lyricsType,
      );

      _downloadedSongs[song.id] = info;
      _statuses[song.id] = DownloadStatus.downloaded;
      _progress[song.id] = 1.0;
      await _saveMetadata();
      notifyListeners();
    } catch (e) {
      debugPrint('DownloadService download failed for ${song.title}: $e');
      _statuses[song.id] = DownloadStatus.failed;
      _progress[song.id] = 0.0;
      notifyListeners();
    }
  }

  SongLyrics? getCachedLyrics(String songId) {
    final info = _downloadedSongs[songId];
    if (info != null && info.lyricsText != null && info.lyricsText!.isNotEmpty) {
      return SongLyrics(
        songId: songId,
        lyricsText: info.lyricsText!,
        lyricsType: info.lyricsType ?? 'plain',
      );
    }
    return null;
  }

  Future<void> removeDownload(String songId) async {
    if (!_isInitialized) await init();
    final info = _downloadedSongs[songId];
    if (info != null) {
      try {
        final file = File(info.localPath);
        if (file.existsSync()) {
          await file.delete();
        }
      } catch (e) {
        debugPrint('Error deleting local file: $e');
      }
      _downloadedSongs.remove(songId);
    }
    _statuses.remove(songId);
    _progress.remove(songId);
    await _saveMetadata();
    notifyListeners();
  }

  Future<void> clearAllDownloads() async {
    if (!_isInitialized) await init();
    final ids = _downloadedSongs.keys.toList();
    for (final id in ids) {
      await removeDownload(id);
    }
  }
}
