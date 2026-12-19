import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:palette_generator/palette_generator.dart';
import 'package:snortify/models/music_models.dart';
import 'package:snortify/providers/playback_provider.dart';
import 'package:snortify/repository/music_repository.dart';
import 'package:snortify/services/download_service.dart';

class FullscreenLyricsScreen extends StatefulWidget {
  final Song song;

  const FullscreenLyricsScreen({super.key, required this.song});

  @override
  State<FullscreenLyricsScreen> createState() => _FullscreenLyricsScreenState();
}

class _FullscreenLyricsScreenState extends State<FullscreenLyricsScreen> {
  final MusicRepository _repository = MusicRepository();
  SongLyrics? _lyrics;
  bool _isLoading = true;
  String? _error;
  Color _backgroundColor = const Color(0xFF1a1a2e);

  final ScrollController _scrollController = ScrollController();
  bool _userIsScrolling = false;
  Timer? _scrollResumeTimer;
  int _activeLineIndex = -1;

  @override
  void initState() {
    super.initState();
    _loadLyrics();
    _extractPalette();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _scrollResumeTimer?.cancel();
    super.dispose();
  }

  Future<void> _extractPalette() async {
    final imageUrl = widget.song.coverUrl;
    if (imageUrl != null && imageUrl.startsWith('http')) {
      try {
        final PaletteGenerator generator =
            await PaletteGenerator.fromImageProvider(NetworkImage(imageUrl));
        if (mounted) {
          setState(() {
            _backgroundColor =
                generator.dominantColor?.color ?? const Color(0xFF1a1a2e);
          });
        }
      } catch (_) {}
    }
  }

  Future<void> _loadLyrics() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      // 1. Try fetching from Supabase
      SongLyrics? lyrics = await _repository.fetchLyrics(widget.song.id);

      // 2. If offline or null, try cache from DownloadService
      lyrics ??= DownloadService.instance.getCachedLyrics(widget.song.id);

      if (!mounted) return;
      setState(() {
        _lyrics = lyrics;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      // Try offline cache fallback
      final cached = DownloadService.instance.getCachedLyrics(widget.song.id);
      setState(() {
        _lyrics = cached;
        _isLoading = false;
        if (cached == null) {
          _error = 'Could not load lyrics: $e';
        }
      });
    }
  }

  void _scrollToActiveLine(int index) {
    if (_userIsScrolling || !_scrollController.hasClients) return;
    if (index < 0 || _lyrics == null || _lyrics!.lines.isEmpty) return;

    // Approximate target offset to center active line
    final targetOffset = (index * 56.0) - 120.0;
    final maxScroll = _scrollController.position.maxScrollExtent;
    final clamped = targetOffset.clamp(0.0, maxScroll);

    _scrollController.animateTo(
      clamped,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<PlaybackProvider>(
      builder: (context, playback, _) {
        final currentPositionMs = playback.position.inMilliseconds;

        // If synchronized lyrics, find active line
        if (_lyrics != null &&
            _lyrics!.lyricsType == 'synchronized' &&
            _lyrics!.lines.isNotEmpty) {
          int newIndex = -1;
          for (int i = 0; i < _lyrics!.lines.length; i++) {
            final line = _lyrics!.lines[i];
            if (line.timestampMs >= 0 && currentPositionMs >= line.timestampMs) {
              newIndex = i;
            }
          }
          if (newIndex != _activeLineIndex) {
            _activeLineIndex = newIndex;
            if (!_userIsScrolling) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                _scrollToActiveLine(_activeLineIndex);
              });
            }
          }
        }

        return Scaffold(
          backgroundColor: Colors.black,
          body: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  _backgroundColor.withValues(alpha: 0.85),
                  Colors.black,
                ],
              ),
            ),
            child: SafeArea(
              child: Column(
                children: [
                  // Header
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.keyboard_arrow_down,
                              color: Colors.white, size: 28),
                          onPressed: () => Navigator.of(context).pop(),
                          tooltip: 'Close Lyrics',
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.song.title,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                widget.song.artistName ?? 'Unknown Artist',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.6),
                                  fontSize: 13,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.refresh,
                              color: Colors.white70, size: 20),
                          onPressed: _loadLyrics,
                          tooltip: 'Reload',
                        ),
                      ],
                    ),
                  ),
                  const Divider(color: Colors.white10, height: 1),

                  // Body
                  Expanded(
                    child: _isLoading
                        ? const Center(
                            child: CircularProgressIndicator(
                                color: Color(0xFFFA2D48)))
                        : _lyrics == null || _lyrics!.lines.isEmpty
                            ? _buildEmptyState()
                            : _lyrics!.lyricsType == 'synchronized'
                                ? _buildSynchronizedLyrics()
                                : _buildPlainLyrics(),
                  ),

                  // Return to current line button if user scrolled away
                  if (_userIsScrolling &&
                      _lyrics?.lyricsType == 'synchronized')
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: FloatingActionButton.extended(
                        backgroundColor: Colors.white24,
                        foregroundColor: Colors.white,
                        elevation: 4,
                        onPressed: () {
                          setState(() => _userIsScrolling = false);
                          _scrollToActiveLine(_activeLineIndex);
                        },
                        label: const Text('Return to Current Line',
                            style: TextStyle(fontSize: 12)),
                        icon: const Icon(Icons.my_location, size: 16),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.05),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.chat_bubble_outline,
                  color: Colors.white38, size: 48),
            ),
            const SizedBox(height: 20),
            const Text(
              'Lyrics aren\'t available for this song yet.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _error ??
                  'Admins can attach lyrics or LRC files when uploading tracks.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.5),
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSynchronizedLyrics() {
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification is ScrollStartNotification) {
          setState(() => _userIsScrolling = true);
          _scrollResumeTimer?.cancel();
        } else if (notification is ScrollEndNotification) {
          _scrollResumeTimer?.cancel();
          _scrollResumeTimer = Timer(const Duration(seconds: 4), () {
            if (mounted) {
              setState(() => _userIsScrolling = false);
              _scrollToActiveLine(_activeLineIndex);
            }
          });
        }
        return false;
      },
      child: ListView.builder(
        controller: _scrollController,
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 120),
        itemCount: _lyrics!.lines.length,
        itemBuilder: (context, index) {
          final line = _lyrics!.lines[index];
          final isActive = index == _activeLineIndex;

          return GestureDetector(
            onTap: () {
              // Seek playback when tapping a line if it has a valid timestamp
              if (line.timestampMs >= 0) {
                final seconds = line.timestampMs ~/ 1000;
                context
                    .read<PlaybackProvider>()
                    .seek(Duration(seconds: seconds));
                setState(() {
                  _activeLineIndex = index;
                  _userIsScrolling = false;
                });
              }
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(
                line.text,
                style: TextStyle(
                  color: isActive
                      ? Colors.white
                      : Colors.white.withValues(alpha: 0.38),
                  fontSize: isActive ? 24 : 20,
                  fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
                  height: 1.4,
                ),
                textAlign: TextAlign.left,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildPlainLyrics() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 36),
      child: Text(
        _lyrics!.lyricsText,
        style: const TextStyle(
          color: Colors.white70,
          fontSize: 18,
          height: 1.6,
          fontWeight: FontWeight.w400,
        ),
      ),
    );
  }
}
