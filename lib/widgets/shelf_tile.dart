import 'package:flutter/material.dart';
import 'package:snortify/widgets/music_tile.dart';

class ShelfTile extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? networkUrl;
  final String? assetPath;
  final VoidCallback? onTap;

  const ShelfTile({
    super.key,
    required this.title,
    this.subtitle,
    this.networkUrl,
    this.assetPath,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return MusicTile(
      title: title,
      subtitle: subtitle,
      networkUrl: networkUrl,
      assetPath: assetPath,
      onTap: onTap,
    );
  }
}