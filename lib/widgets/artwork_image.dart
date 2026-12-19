import 'package:flutter/material.dart';

/// Renders artwork from either a bundled asset or a remote URL.
///
/// Callers holding a Supabase value (already resolved to a public URL by
/// `StorageHelper`) should pass [networkUrl]; existing screens that reference
/// files in `assets/` keep passing [assetPath].
class ArtworkImage extends StatelessWidget {
  final String? assetPath;
  final String? networkUrl;
  final double? width;
  final double? height;
  final BoxFit fit;

  const ArtworkImage({
    super.key,
    this.assetPath,
    this.networkUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) {
    Widget fallback = Container(
      width: width,
      height: height,
      color: const Color(0xFF2C2C2E),
      child: const Center(
        child: Icon(Icons.music_note, color: Colors.white54, size: 24),
      ),
    );

    final hasAsset = assetPath != null && assetPath!.trim().isNotEmpty;
    final hasNetwork = networkUrl != null && networkUrl!.trim().isNotEmpty;

    if (!hasAsset && !hasNetwork) {
      return fallback;
    }

    Widget errorBuilder(BuildContext context, Object error, StackTrace? stack) {
      return fallback;
    }

    if (hasAsset) {
      return Image.asset(
        assetPath!.trim(),
        width: width,
        height: height,
        fit: fit,
        errorBuilder: errorBuilder,
      );
    }

    if (hasNetwork) {
      return Image.network(
        networkUrl!.trim(),
        width: width,
        height: height,
        fit: fit,
        errorBuilder: errorBuilder,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return Container(
            width: width,
            height: height,
            color: const Color(0xFF2C2C2E),
            child: const Center(
              child: SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white24,
                ),
              ),
            ),
          );
        },
      );
    }

    return fallback;
  }
}
