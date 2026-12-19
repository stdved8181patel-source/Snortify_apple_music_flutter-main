import 'package:flutter/material.dart';
import 'package:snortify/layout_breakpoints.dart';
import 'package:snortify/widgets/music_tile.dart';

/// A titled, horizontally scrolling row of cover-art tiles.
///
/// Used by the Browse and Library tabs for the Snortify "shelf" pattern —
/// heading with a trailing chevron, then a horizontally scrolling strip.
class ContentShelf extends StatelessWidget {
  final String title;
  final String? subtitle;
  final int itemCount;
  final Widget Function(BuildContext context, int index) itemBuilder;

  /// Largest width of each tile's artwork.
  ///
  /// The real width is `min(itemWidth, a fraction of the available width)`, so
  /// a phone still shows a peek of the next tile — which is what tells the
  /// user the row scrolls at all.
  final double itemWidth;

  const ContentShelf({
    super.key,
    required this.title,
    required this.itemCount,
    required this.itemBuilder,
    this.subtitle,
    this.itemWidth = 180,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Scale tile width based on available space - Apple Music uses wider
        // tiles on larger screens, peeking on smaller screens
        final width = (constraints.maxWidth / 2.6).clamp(110.0, itemWidth);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Section header with gradient accent
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          letterSpacing: -0.5,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF8E8E93),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                // Apple Music-style chevron icon
                const Icon(
                  Icons.chevron_right,
                  color: Color(0xFF8E8E93),
                  size: 22,
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Scrollable shelf of tiles
            SizedBox(
              height: _tileHeight(width),
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                itemCount: itemCount,
                separatorBuilder: (_, _) => const SizedBox(width: 16),
                itemBuilder: (context, index) =>
                    SizedBox(width: width, child: itemBuilder(context, index)),
              ),
            ),
          ],
        );
      },
    );
  }

  /// Height of a tile whose artwork is [width] square, including label block.
  double _tileHeight(double width) => width + 48;
}