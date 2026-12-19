import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:snortify/models/music_models.dart';
import 'package:snortify/providers/playback_provider.dart';
import 'package:snortify/providers/favorites_provider.dart';
import 'package:snortify/repository/music_repository.dart';
import 'package:snortify/widgets/artwork_image.dart';
import 'package:snortify/widgets/song_list_item.dart';
import 'package:snortify/widgets/add_to_playlist_sheet.dart';
import 'package:snortify/layout_breakpoints.dart';

/// Full album view: cover, metadata, action bar and the ordered tracklist.
///
/// Takes an [album] (not an id) so it can render immediately from whatever the
/// parent already has, then fetches the tracklist for [Album.id].
class AlbumDetailScreen extends StatefulWidget {
  final Album album;

  const AlbumDetailScreen({super.key, required this.album});

  @override
  State<AlbumDetailScreen> createState() => _AlbumDetailScreenState();
}

class _AlbumDetailScreenState extends State<AlbumDetailScreen> {
  late Future<List<Song>> _songsFuture;

  @override
  void initState() {
    super.initState();
    _songsFuture = MusicRepository().fetchSongsForAlbum(widget.album.id);
  }

  void _reload() {
    setState(() {
      _songsFuture = MusicRepository().fetchSongsForAlbum(widget.album.id);
    });
  }

  Future<void> _play(List<Song> songs, {bool shuffle = false}) async {
    if (songs.isEmpty) return;

    final messenger = ScaffoldMessenger.of(context);
    final playback = context.read<PlaybackProvider>();

    // Shuffle up front so the queue order is shuffled before the first track
    // loads — toggling it afterwards would reshuffle around the current song.
    if (shuffle && !playback.shuffleEnabled) {
      playback.toggleShuffle();
    } else if (!shuffle && playback.shuffleEnabled) {
      playback.toggleShuffle();
    }

    try {
      await playback.playQueue(songs, 0);
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Could not play ${widget.album.title}: $e')),
      );
    }
  }

  Future<void> _playFrom(List<Song> songs, int index) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await context.read<PlaybackProvider>().playQueue(songs, index);
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Could not play: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final album = widget.album;
    final playback = context.watch<PlaybackProvider>();

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;

        return Scaffold(
          backgroundColor: const Color(0xFF121212),
          body: Stack(
            children: [
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 380,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        const Color(0xFFFA2D48).withValues(alpha: 0.15),
                        const Color(0xFF121212).withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
              FutureBuilder<List<Song>>(
                future: _songsFuture,
                builder: (context, snapshot) {
                  final songs = snapshot.data ?? const <Song>[];

                  return CustomScrollView(
                    slivers: [
                      _buildAppBar(album),
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: pagePadding(width, top: 8, bottom: 120),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildHeader(album, songs, width),
                              const SizedBox(height: 24),
                              _buildActionBar(songs, album),
                              const SizedBox(height: 24),
                              if (snapshot.connectionState == ConnectionState.waiting)
                                const _TrackListSkeleton()
                              else if (snapshot.hasError)
                                _TrackListMessage(
                                  icon: Icons.cloud_off,
                                  message: "Couldn't load tracks",
                                  actionLabel: 'Try Again',
                                  onAction: _reload,
                                )
                              else if (songs.isEmpty)
                                const _TrackListMessage(
                                  icon: Icons.music_off,
                                  message: 'No tracks in this album yet.',
                                )
                              else
                                ...List.generate(songs.length, (index) {
                                  final song = songs[index];
                                  final isCurrent =
                                      playback.currentSong?.id == song.id &&
                                          playback.isPlaying;
                                  return SongListItem(
                                    trackNumber: index + 1,
                                    title: song.title,
                                    songId: song.id,
                                    duration: song.durationLabel,
                                    networkUrl: song.coverUrl ?? album.coverUrl,
                                    assetPath: song.assetPath ?? album.assetPath,
                                    song: song,
                                    isActive: isCurrent,
                                    onTap: () => _playFrom(songs, index),
                                  );
                                }),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAppBar(Album album) {
    return SliverAppBar(
      pinned: true,
      expandedHeight: 0,
      backgroundColor: const Color(0xFF121212),
      surfaceTintColor: Colors.transparent,
      title: Text(
        album.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: Colors.white, fontSize: 16),
      ),
    );
  }

  Widget _buildHeader(Album album, List<Song> songs, double width) {
    final totalSeconds = songs.fold<int>(
      0,
      (sum, song) => sum + (song.durationSeconds ?? 0),
    );

    final details = <String>[
      if (album.genre != null) album.genre!,
      if (album.releaseYear != null) album.releaseYear.toString(),
      if (songs.isNotEmpty) '${songs.length} songs',
      if (totalSeconds > 0) _formatMinutes(totalSeconds),
    ].join(' · ');

    final artwork = ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        width: isMobileWidth(width) ? 100 : 240,
        height: isMobileWidth(width) ? 100 : 240,
        child: ArtworkImage(
          networkUrl: album.coverUrl,
          assetPath: album.assetPath,
        ),
      ),
    );

    final text = Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            album.title,
            style: TextStyle(
              fontSize: isMobileWidth(width) ? 22 : 32,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 6),
          if (album.artist != null)
            Text(
              album.artist!.name,
              style: const TextStyle(
                fontSize: 16,
                color: Colors.white70,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          const SizedBox(height: 8),
          if (details.isNotEmpty)
            Text(
              details,
              style: const TextStyle(
                color: Colors.white54,
                fontSize: 12,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
        ],
      ),
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        artwork,
        SizedBox(width: isMobileWidth(width) ? 16 : 32),
        text,
      ],
    );
  }

  Widget _buildActionBar(List<Song> songs, Album album) {
    final canPlay = songs.isNotEmpty;

    return Row(
      children: [
        ElevatedButton.icon(
          onPressed: canPlay ? () => _play(songs) : null,
          icon: const Icon(Icons.play_arrow, size: 20),
          label: const Text('Play'),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFFA2D48),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            reverse: true,
            child: Row(
              children: [
                IconButton(
                  iconSize: 26,
                  color: Colors.white70,
                  tooltip: 'Shuffle',
                  icon: const Icon(Icons.shuffle),
                  onPressed: canPlay ? () => _play(songs, shuffle: true) : null,
                ),
                Consumer<FavoritesProvider>(
                  builder: (context, favorites, _) {
                    final allFavorited = songs.isNotEmpty &&
                        songs.every((s) => favorites.isFavorite(s.id));
                    return IconButton(
                      iconSize: 26,
                      color: allFavorited
                          ? const Color(0xFFFA2D48)
                          : Colors.white70,
                      tooltip: allFavorited
                          ? 'Remove from Favorites'
                          : 'Add to Favorites',
                      icon: Icon(
                        allFavorited
                            ? Icons.favorite
                            : Icons.favorite_border,
                      ),
                      onPressed: songs.isEmpty
                          ? null
                          : () async {
                              final targetState = !allFavorited;
                              for (final song in songs) {
                                if (favorites.isFavorite(song.id) !=
                                    targetState) {
                                  await favorites.toggle(song.id);
                                }
                              }
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      targetState
                                          ? 'Added "${album.title}" to Favorites'
                                          : 'Removed "${album.title}" from Favorites',
                                    ),
                                  ),
                                );
                              }
                            },
                    );
                  },
                ),
                IconButton(
                  iconSize: 26,
                  color: Colors.white70,
                  tooltip: 'Add to Playlist',
                  icon: const Icon(Icons.bookmark_border),
                  onPressed: songs.isEmpty
                      ? null
                      : () => showAddCollectionToPlaylistSheet(
                            context,
                            collectionTitle: album.title,
                            songs: songs,
                          ),
                ),
                IconButton(
                  iconSize: 26,
                  color: Colors.white70,
                  tooltip: 'Download',
                  icon: const Icon(Icons.download),
                  onPressed: songs.isEmpty
                      ? null
                      : () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Downloaded ${songs.length} tracks from "${album.title}"',
                              ),
                            ),
                          );
                        },
                ),
                PopupMenuButton<String>(
                  tooltip: 'More',
                  iconSize: 26,
                  icon: const Icon(Icons.more_horiz, color: Colors.white70),
                  color: const Color(0xFF2C2C2E),
                  onSelected: (value) async {
                    final playback = context.read<PlaybackProvider>();
                    final messenger = ScaffoldMessenger.of(context);
                    if (value == 'playNext') {
                      for (final song in songs.reversed) {
                        playback.insertNext(song);
                      }
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(
                            'Added ${songs.length} tracks to play next',
                          ),
                        ),
                      );
                    } else if (value == 'addToQueue') {
                      for (final song in songs) {
                        playback.addToQueue(song);
                      }
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(
                            'Added ${songs.length} tracks to queue',
                          ),
                        ),
                      );
                    } else if (value == 'share') {
                      messenger.showSnackBar(
                        const SnackBar(
                          content: Text('Link copied to clipboard'),
                        ),
                      );
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'playNext',
                      child: Row(
                        children: [
                          Icon(
                            Icons.playlist_play,
                            size: 18,
                            color: Colors.white70,
                          ),
                          SizedBox(width: 12),
                          Text(
                            'Play Next',
                            style: TextStyle(color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'addToQueue',
                      child: Row(
                        children: [
                          Icon(
                            Icons.queue_music,
                            size: 18,
                            color: Colors.white70,
                          ),
                          SizedBox(width: 12),
                          Text(
                            'Add to Queue',
                            style: TextStyle(color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'share',
                      child: Row(
                        children: [
                          Icon(
                            Icons.share,
                            size: 18,
                            color: Colors.white70,
                          ),
                          SizedBox(width: 12),
                          Text(
                            'Share',
                            style: TextStyle(color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  static String _formatMinutes(int totalSeconds) {
    final minutes = totalSeconds ~/ 60;
    return '$minutes min';
  }
}

class _TrackListSkeleton extends StatelessWidget {
  const _TrackListSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(
        5,
        (index) => Container(
          height: 42,
          margin: const EdgeInsets.symmetric(vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.04),
            borderRadius: BorderRadius.circular(6),
          ),
        ),
      ),
    );
  }
}

class _TrackListMessage extends StatelessWidget {
  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _TrackListMessage({
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Center(
        child: Column(
          children: [
            Icon(icon, color: Colors.white24, size: 32),
            const SizedBox(height: 12),
            Text(
              message,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 15,
              ),
            ),
            if (actionLabel != null) ...[
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: onAction,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white24),
                ),
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
