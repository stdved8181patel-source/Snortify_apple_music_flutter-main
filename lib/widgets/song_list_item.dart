import 'package:flutter/material.dart';
import 'package:snortify/models/music_models.dart';
import 'package:snortify/widgets/artwork_image.dart';
import 'package:snortify/widgets/favorite_button.dart';
import 'package:snortify/widgets/download_button.dart';

/// A single row in a song list (album tracklist, favorites, search results).
///
/// Shares the same artwork + label style as [MusicTile] for visual consistency.
class SongListItem extends StatelessWidget {
  final int trackNumber;
  final String title;
  final String songId;
  final String duration;
  final String? networkUrl;
  final String? assetPath;
  final Song? song;
  final bool isActive;
  final VoidCallback? onTap;

  const SongListItem({
    super.key,
    required this.trackNumber,
    required this.title,
    required this.songId,
    required this.duration,
    this.networkUrl,
    this.assetPath,
    this.song,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tile = Row(
      children: [
        // Track number
        Container(
          width: 32,
          height: 32,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isActive ? const Color(0xFFFA2D48) : Colors.white.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            '$trackNumber',
            style: TextStyle(
              color: isActive ? Colors.white : Colors.white54,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(width: 12),
        // Artwork
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: ArtworkImage(
            width: 48,
            height: 48,
            networkUrl: networkUrl,
            assetPath: assetPath,
          ),
        ),
        const SizedBox(width: 12),
        // Title and duration
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: isActive ? Colors.white : Colors.white70,
                  fontWeight: FontWeight.w500,
                  fontSize: 14,
                  overflow: TextOverflow.ellipsis,
                ),
                maxLines: 1,
              ),
              const SizedBox(height: 2),
              Text(
                duration,
                style: TextStyle(
                  color: Colors.white54,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        // Favorite button
        FavoriteButton(songId: songId, iconSize: 20),
        // Download button
        if (song != null) DownloadButton(song: song!, iconSize: 20),
      ],
    );

    if (onTap == null) return tile;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: MouseRegion(cursor: SystemMouseCursors.click, child: tile),
    );
  }
}
