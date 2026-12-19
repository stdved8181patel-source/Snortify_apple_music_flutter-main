import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:snortify/widgets/artwork_image.dart';

class MusicTile extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? assetPath;
  final String? networkUrl;
  final VoidCallback? onTap;

  const MusicTile({
    super.key,
    required this.title,
    this.subtitle,
    this.assetPath,
    this.networkUrl,
    this.onTap,
  }) : assert(
         assetPath != null || networkUrl != null,
         'Provide at least one of assetPath or networkUrl.',
       );

  @override
  Widget build(BuildContext context) {
    final tile = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Artwork
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: AspectRatio(
            aspectRatio: 1,
            child: ArtworkImage(assetPath: assetPath, networkUrl: networkUrl),
          ),
        ),
        const SizedBox(height: 6),
        // Title with Apple Music-style typography
        Flexible(
          child: Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 13,
              height: 1.3,
            ),
          ),
        ),
        if (subtitle != null)
          Flexible(
            child: Text(
              subtitle!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF8E8E93),
                fontSize: 11,
                height: 1.2,
              ),
            ),
          ),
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