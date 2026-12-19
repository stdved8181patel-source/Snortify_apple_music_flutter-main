import 'package:flutter/material.dart';
import 'package:snortify/widgets/music_tile.dart';
import 'package:snortify/widgets/artwork_image.dart';
import 'package:snortify/models/music_models.dart';
import 'package:snortify/repository/music_repository.dart';
import 'package:snortify/screens/album_detail_screen.dart';
import 'package:snortify/layout_breakpoints.dart';

/// Sections of the Listen Now tab, in pill order.
///
/// [feed] is the page itself; the rest are not real destinations yet — Radio
/// has a stub screen, Charts has no play-count data behind it, and Music
/// Videos / Spatial Audio need streams this catalogue does not have. They
/// exist so the pills respond to taps and can show a real selected state
/// rather than six dead labels.
enum _ListenNowSection { feed, new_, charts, radio, videos, spatial }

extension on _ListenNowSection {
  String get label => switch (this) {
    _ListenNowSection.feed => 'For You',
    _ListenNowSection.new_ => 'New',
    _ListenNowSection.charts => 'Charts',
    _ListenNowSection.radio => 'Radio',
    _ListenNowSection.videos => 'Music Videos',
    _ListenNowSection.spatial => 'Spatial Audio',
  };

}

/// One entry in an editorial shelf that is built from local assets rather than
/// the catalogue.
///
/// Kept as a class instead of a plain record so the mood tiles can carry the
/// fallback colour the design shows when there is no cover to lean on.
class _ShelfEntry {
  final String title;
  final String subtitle;
  final String asset;
  final Color color;

  const _ShelfEntry({
    required this.title,
    required this.subtitle,
    required this.asset,
    required this.color,
  });
}

/// "Find Your Mood" — six coloured, text-forward tiles that lead the phone design.
/// The colour blocks read as editorial sections rather than catalogue-backed
/// moods. Artwork is the app's own playlist art.
const List<_ShelfEntry> _moodTiles = [
  _ShelfEntry(
    title: 'Chill',
    subtitle: 'Relax & unwind',
    asset: 'assets/playlists/chill.jpg',
    color: Color(0xFF2E5A78),
  ),
  _ShelfEntry(
    title: 'Feel Good',
    subtitle: 'Bright & upbeat',
    asset: 'assets/playlists/favourites.webp',
    color: Color(0xFF7A3B6B),
  ),
  _ShelfEntry(
    title: 'Pop Hits',
    subtitle: 'Right now',
    asset: 'assets/featured/pop_deluxe.jpg',
    color: Color(0xFF8A4A3C),
  ),
  _ShelfEntry(
    title: 'Metal',
    subtitle: 'Heavy rotation',
    asset: 'assets/playlists/metal.jpg',
    color: Color(0xFF3A3A42),
  ),
  _ShelfEntry(
    title: 'Linkin Park',
    subtitle: 'Essential tracks',
    asset: 'assets/playlists/linkinpark.jpeg',
    color: Color(0xFF4A4A54),
  ),
  _ShelfEntry(
    title: 'International',
    subtitle: 'Sounds of the world',
    asset: 'assets/playlists/international.webp',
    color: Color(0xFF2F6B5E),
  ),
];


class ListenNowScreen extends StatefulWidget {
  const ListenNowScreen({super.key});

  @override
  State<ListenNowScreen> createState() => _ListenNowScreenState();
}

class _MoodTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final String assetPath;
  final Color color;

  const _MoodTile({
    required this.title,
    required this.subtitle,
    required this.assetPath,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Artwork with subtle overlay
          ArtworkImage(assetPath: assetPath),
          // Tinted overlay for text readability - Apple Music style
          ColoredBox(color: color.withValues(alpha: 0.55)),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.72),
                  Colors.transparent,
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NewReleaseCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String? assetPath;
  final String? networkUrl;
  final VoidCallback? onTap;

  const _NewReleaseCard({
    required this.title,
    required this.subtitle,
    this.assetPath,
    this.networkUrl,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: 76,
        decoration: BoxDecoration(
          color: const Color(0xFF1C1C1E),
          borderRadius: BorderRadius.circular(12),
        ),
        clipBehavior: Clip.antiAlias,
        child: Row(
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: ArtworkImage(
                assetPath: assetPath,
                networkUrl: networkUrl,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    'NEW RELEASE',
                    style: TextStyle(
                      color: Color(0xFFFA2D48),
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF8E8E93),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: Icon(Icons.chevron_right, color: Colors.white38, size: 20),
            ),
          ],
        ),
      ),
    );
  }
}

class _ListenNowScreenState extends State<ListenNowScreen> {
  late Future<List<Album>> _albumsFuture;

  _ListenNowSection _section = _ListenNowSection.feed;

  /// Created on first use so a rebuilt frame doesn't hand the pill strip a
  /// fresh controller and reset its scroll position.
  ScrollController? _pillScrollController;

  /// Albums handed to the mobile "Latest Albums" shelf.
  ///
  /// Kept as plain state rather than read straight off the future inside
  /// `build`, because a shelf states its item count up front — a
  /// `FutureBuilder` can only hand the whole shelf over as one future child,
  /// and dropping one inside the shelf's slot would put a scroll view inside a
  /// scroll view.
  @override
  void dispose() {
    _pillScrollController?.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _albumsFuture = MusicRepository().fetchFeaturedAlbums();
  }

  void _reload() {
    setState(() {
      _albumsFuture = MusicRepository().fetchFeaturedAlbums();
    });
  }

  void _selectSection(_ListenNowSection section) {
    if (_section == section) return;
    setState(() => _section = section);
  }

  /// Opens the full album view, where tracks can be inspected and played.
  void _openAlbum(Album album) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => AlbumDetailScreen(album: album)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final isMobile = isMobileWidth(width);
        // The scaffold has no AppBar, so nothing claims the status bar for us —
        // the pill strip would otherwise start at y=0, under the clock and the
        // camera cutout.
        final topInset = pageTopInset(context, base: 20);

        return Scaffold(
          backgroundColor: const Color(0xFF121212),
          body: SingleChildScrollView(
            padding: pagePadding(width, top: topInset, bottom: 120),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Navigation Pill — scrolls sideways once its tabs stop
                // fitting, instead of overflowing the page.
                Align(alignment: Alignment.centerLeft, child: _buildNavPill()),

                // Full-bleed hero "Pre-Add Now" card that leads the phone design.
                // On wider screens it appears two-up in the featured cards row below.
                const SizedBox(height: 24),

                // Featured cards row - two on desktop, one on phone
                if (isMobile) ...[_buildFeaturedHeroCard()] else ...[
                  Row(
                    children: [
                      const SizedBox(width: 24),
                      _buildFeaturedCard(
                        'PRE-ADD NOW',
                        'Cloud 9',
                        'Megan Moroney',
                        'assets/featured/claud9.webp',
                        height: isMobile ? 190 : 280,
                        expand: false,
                      ),
                      const SizedBox(width: 24),
                      _buildFeaturedCard(
                        'UPDATED PLAYLIST',
                        'Pop Deluxe',
                        'Snortify Pop',
                        'assets/featured/pop_deluxe.jpg',
                        height: isMobile ? 190 : 280,
                        expand: false,
                      ),
                      const SizedBox(width: 24),
                    ],
                  ),
                  const SizedBox(height: 48),
                ],

                const SizedBox(height: 48),

                // "New Releases For You" section - Snortify style
                _buildNewReleasesSection(isMobile: isMobile),
                const SizedBox(height: 48),

                // "Latest Albums For You" - live from Supabase
                const Text(
                  "Latest Albums For You",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                FutureBuilder<List<Album>>(
                  future: _albumsFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState ==
                        ConnectionState.waiting) {
                      return const SizedBox(
                        height: 200,
                        child: Center(
                          child: CircularProgressIndicator(
                            color: Colors.white24,
                          ),
                        ),
                      );
                    }

                    if (snapshot.hasError) {
                      return _buildErrorState(snapshot.error!);
                    }

                    final albums = snapshot.data ?? const <Album>[];
                    if (albums.isEmpty) {
                      return _buildEmptyState();
                    }

                    return LayoutBuilder(
                      builder: (context, gridConstraints) {
                        // Columns follow the available width rather than being
                        // fixed at four — three columns on a 360dp phone left
                        // each tile ~120dp wide and overflowed.
                        const spacing = 16.0;
                        final columns = gridColumnCount(
                          gridConstraints.maxWidth,
                          minItemWidth: isMobile ? 120 : 140,
                          spacing: spacing,
                          max: 4,
                        );
                        // Ratio derived from the cell width the delegate is
                        // about to produce. The previous constant 0.85 was
                        // about 35px short of what a two-line title plus a
                        // subtitle needs, so the second line was painted
                        // outside the cell and clipped.
                        final tileWidth = gridTileWidth(
                          gridConstraints.maxWidth,
                          columns,
                          spacing: spacing,
                        );

                        return GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: columns,
                            childAspectRatio: tileChildAspectRatio(
                              tileWidth,
                            ),
                            crossAxisSpacing: spacing,
                            mainAxisSpacing: spacing,
                          ),
                          itemCount: albums.length,
                          itemBuilder: (context, index) {
                            final album = albums[index];
                            return MusicTile(
                              title: album.title,
                              subtitle: album.artist?.name,
                              networkUrl: album.coverUrl,
                              onTap: () => _openAlbum(album),
                            );
                          },
                        );
                      },
                    );
                  },
                ),

                const SizedBox(height: 28),
              ],
            ),
          ),
        );
      },
    );
  }

  /// The phone hero card: full-width pre-add card
  Widget _buildFeaturedHeroCard() {
    return _buildFeaturedCard(
      'PRE-ADD NOW',
      'Cloud 9',
      'Megan Moroney',
      'assets/featured/claud9.webp',
      height: 220,
      expand: false,
    );
  }

  /// A featured card with artwork, label, and artist.
  ///
  /// `expand: true` wraps in `Expanded` for half-width two-up layout.
  /// `expand: false` is a full-width hero that sits directly in the Column.
  Widget _buildFeaturedCard(
    String label,
    String title,
    String artist,
    String assetPath, {
    required double height,
    bool expand = true,
  }) {
    final card = SizedBox(
      height: height,
      child: Container(
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(16)),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Positioned.fill(child: ArtworkImage(assetPath: assetPath)),
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.8),
                      Colors.black.withValues(alpha: 0.3),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.45, 1.0],
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: 16,
              left: 14,
              right: 14,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    return expand ? Expanded(child: card) : card;
  }

  /// The "New Releases For You" section - horizontal release cards.
  Widget _buildNewReleasesSection({required bool isMobile}) {
    return FutureBuilder<List<Album>>(
      future: _albumsFuture,
      builder: (context, snapshot) {
        final albums = snapshot.data ?? const <Album>[];
        if (albums.isEmpty) {
          return const SizedBox.shrink();
        }
        final displayAlbums = albums.take(4).toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "New Releases For You",
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            ListView.separated(
              physics: const NeverScrollableScrollPhysics(),
              shrinkWrap: true,
              itemCount: displayAlbums.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final album = displayAlbums[index];
                return _NewReleaseCard(
                  title: album.title,
                  subtitle: album.artist?.name ?? album.genre ?? 'Album',
                  networkUrl: album.coverUrl,
                  assetPath: album.assetPath,
                  onTap: () => _openAlbum(album),
                );
              },
            ),
          ],
        );
      },
    );
  }


  /// One pill. A `GestureDetector` with an opaque hit-test behaviour rather
  /// than `InkWell`: the pill's own padding is what the user aims at, and
  /// `InkWell` needs a `Material` ancestor to paint its splash, which would
  /// mean giving the strip a background it does not have.
  Widget _navItem(
    _ListenNowSection section, {
      required ScrollController controller,
    }) {
    final selected = _section == section;
    final index = section.index;

    return Semantics(
      button: true,
      selected: selected,
      label: section.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          _selectSection(section);
          _revealPill(index, controller);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          decoration: BoxDecoration(
            color: selected
                ? Colors.white.withValues(alpha: 0.12)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(50),
          ),
          child: Text(
            section.label,
            style: TextStyle(
              color: selected ? Colors.white : Colors.white54,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  /// Scrolls the pill at [index] into view without changing the strip's size.
  void _revealPill(int index, ScrollController controller) {
    if (!controller.hasClients) return;

    // 32px of horizontal padding per pill, plus roughly half the average
    // label width. Only approximate, and only used as a scroll target.
    var offset = 0.0;
    for (var i = 0; i < index; i++) {
      offset += 32 + (_ListenNowSection.values[i].label.length * 7.2);
    }

    final position = controller.position;
    final target = (offset - position.viewportDimension / 2).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );

    controller.animateTo(
      target,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
  }

  Widget _buildNavPill() {
    // A real scroll controller so selecting a pill can bring the chosen tab
    // back into view — without one, tapping "Spatial Audio" leaves the
    // highlight off-screen at the end of the strip.
    final controller = _pillScrollController ??= ScrollController();

    return SingleChildScrollView(
      controller: controller,
      scrollDirection: Axis.horizontal,
      // Vertical overflow is intentional here (items may be pulled slightly out
      // of view while scrolling); horizontal is the axis that must never
      // report an overflow.
      clipBehavior: Clip.none,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.03),
          borderRadius: BorderRadius.circular(50),
          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
          for (final section in _ListenNowSection.values)
            _navItem(section, controller: controller),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(Object error) {
    return SizedBox(
      height: 220,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, color: Colors.white24, size: 32),
            const SizedBox(height: 12),
            const Text(
              "Couldn't load albums",
              style: TextStyle(color: Colors.white70, fontSize: 15),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: _reload,
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Colors.white24),
              ),
              child: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return SizedBox(
      height: 220,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              "No albums yet",
              style: TextStyle(color: Colors.white70, fontSize: 15),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: _reload,
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Colors.white24),
              ),
              child: const Text('Refresh'),
            ),
          ],
        ),
      ),
    );
  }
}