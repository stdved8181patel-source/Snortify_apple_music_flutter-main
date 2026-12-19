import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:snortify/models/music_models.dart';
import 'package:snortify/services/download_service.dart';

class DownloadButton extends StatelessWidget {
  final Song song;
  final double iconSize;

  const DownloadButton({
    super.key,
    required this.song,
    this.iconSize = 18,
  });

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: DownloadService.instance,
      child: Consumer<DownloadService>(
        builder: (context, downloadService, _) {
          final status = downloadService.getStatus(song.id);
          final progress = downloadService.getProgress(song.id);

          switch (status) {
            case DownloadStatus.downloaded:
              return IconButton(
                iconSize: iconSize,
                tooltip: 'Downloaded (Tap to remove)',
                icon: const Icon(Icons.download_done, color: Color(0xFFFA2D48)),
                onPressed: () async {
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      backgroundColor: const Color(0xFF1C1C1E),
                      title: const Text('Remove Download?',
                          style: TextStyle(color: Colors.white)),
                      content: Text(
                          '"${song.title}" will be removed from your downloads.',
                          style: const TextStyle(color: Colors.white70)),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(ctx).pop(false),
                          child: const Text('Cancel'),
                        ),
                        TextButton(
                          onPressed: () => Navigator.of(ctx).pop(true),
                          child: const Text('Remove',
                              style: TextStyle(color: Color(0xFFFA2D48))),
                        ),
                      ],
                    ),
                  );
                  if (confirmed == true) {
                    await downloadService.removeDownload(song.id);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Removed "${song.title}" download')),
                      );
                    }
                  }
                },
              );

            case DownloadStatus.downloading:
              return SizedBox(
                width: iconSize + 6,
                height: iconSize + 6,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CircularProgressIndicator(
                      value: progress > 0 ? progress : null,
                      strokeWidth: 2,
                      color: const Color(0xFFFA2D48),
                    ),
                    Text(
                      '${(progress * 100).toInt()}%',
                      style: const TextStyle(
                          color: Colors.white70, fontSize: 8),
                    ),
                  ],
                ),
              );

            case DownloadStatus.failed:
              return IconButton(
                iconSize: iconSize,
                tooltip: 'Download failed (Tap to retry)',
                icon: const Icon(Icons.error_outline, color: Colors.orangeAccent),
                onPressed: () => downloadService.downloadSong(song),
              );

            case DownloadStatus.notDownloaded:
              return IconButton(
                iconSize: iconSize,
                tooltip: 'Download for offline playback',
                icon: const Icon(Icons.download, color: Colors.white60),
                onPressed: () async {
                  await downloadService.downloadSong(song);
                  if (context.mounted) {
                    final newStatus = downloadService.getStatus(song.id);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          newStatus == DownloadStatus.downloaded
                              ? 'Downloaded "${song.title}" for offline playback'
                              : 'Failed to download "${song.title}"',
                        ),
                      ),
                    );
                  }
                },
              );
          }
        },
      ),
    );
  }
}
