import 'package:flutter/material.dart';

import 'package:snortify/models/music_models.dart';
import 'package:snortify/repository/music_repository.dart';

/// Shows a sheet listing the user's playlists, and adds [song] to whichever
/// one they tap.
Future<void> showAddToPlaylistSheet(
  BuildContext context, {
  required String songId,
  required String songTitle,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: const Color(0xFF2C2C2E),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    isScrollControlled: true,
    builder: (sheetContext) =>
        _AddToPlaylistSheet(songId: songId, songTitle: songTitle),
  );
}

/// Shows a sheet listing the user's playlists, and adds all [songs] in a collection
/// (album or playlist) to whichever one they tap.
Future<void> showAddCollectionToPlaylistSheet(
  BuildContext context, {
  required String collectionTitle,
  required List<Song> songs,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: const Color(0xFF2C2C2E),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    isScrollControlled: true,
    builder: (sheetContext) => _AddCollectionToPlaylistSheet(
      collectionTitle: collectionTitle,
      songs: songs,
    ),
  );
}

class _AddToPlaylistSheet extends StatefulWidget {
  final String songId;
  final String songTitle;

  const _AddToPlaylistSheet({required this.songId, required this.songTitle});

  @override
  State<_AddToPlaylistSheet> createState() => _AddToPlaylistSheetState();
}

class _AddToPlaylistSheetState extends State<_AddToPlaylistSheet> {
  final MusicRepository _repository = MusicRepository();

  List<Playlist> _playlists = const [];
  bool _isLoading = true;
  String? _error;
  String? _busyPlaylistId;
  bool _isCreating = false;

  @override
  void initState() {
    super.initState();
    _loadPlaylists();
  }

  Future<void> _loadPlaylists() async {
    try {
      final playlists = await _repository.fetchUserPlaylists();
      if (!mounted) return;
      setState(() {
        _playlists = playlists;
        _isLoading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  void _finish(String message, {bool isError = false}) {
    final navigator = Navigator.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? const Color(0xFF8E1B2A) : null,
      ),
    );
    navigator.pop();
  }

  Future<void> _addTo(Playlist playlist) async {
    setState(() => _busyPlaylistId = playlist.id);

    try {
      await _repository.addSongToPlaylist(playlist.id, widget.songId);
      _finish('Added "${widget.songTitle}" to ${playlist.title}');
    } catch (e) {
      if (!mounted) return;
      setState(() => _busyPlaylistId = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Couldn't add to ${playlist.title}"),
          backgroundColor: const Color(0xFF8E1B2A),
        ),
      );
    }
  }

  Future<void> _createAndAdd(String title) async {
    setState(() => _busyPlaylistId = _newPlaylistRowId);

    try {
      final playlist = await _repository.createPlaylist(title);
      await _repository.addSongToPlaylist(playlist.id, widget.songId);
      _finish('Created ${playlist.title} and added "${widget.songTitle}"');
    } catch (e) {
      if (!mounted) return;
      setState(() => _busyPlaylistId = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e is MusicRepositoryException &&
                    e.message.startsWith('Playlist needs a title')
                ? 'Give the playlist a name first'
                : "Couldn't create that playlist",
          ),
          backgroundColor: const Color(0xFF8E1B2A),
        ),
      );
    }
  }

  static const _newPlaylistRowId = '__new__';

  Future<String?> _promptForTitle() {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1C1C1E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetContext) => const _NewPlaylistSheet(),
    );
  }

  Future<void> _startNewPlaylist() async {
    setState(() {
      _isCreating = true;
      _busyPlaylistId = _newPlaylistRowId;
    });

    final title = await _promptForTitle();
    if (!mounted) return;

    if (title == null) {
      setState(() {
        _isCreating = false;
        _busyPlaylistId = null;
      });
      return;
    }

    await _createAndAdd(title);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: _isCreating ? 520 : 420,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 16),
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'Add to Playlist',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(height: 12),
            Flexible(child: _buildBody()),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: Center(child: CircularProgressIndicator(color: Colors.white54)),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _NewPlaylistTile(
          isBusy: _busyPlaylistId == _newPlaylistRowId,
          onPressed: _startNewPlaylist,
        ),
        const Divider(height: 1, color: Colors.white12),
        if (_error != null)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Text(
              "Couldn't load your playlists.",
              style: TextStyle(color: Colors.white54),
            ),
          )
        else if (_playlists.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Text(
              "You don't have any playlists yet — make one above.",
              style: TextStyle(color: Colors.white54),
            ),
          )
        else
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: _playlists.length,
              itemBuilder: (context, index) {
                final playlist = _playlists[index];
                final isBusy = _busyPlaylistId == playlist.id;

                return ListTile(
                  enabled: _busyPlaylistId == null,
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.white10,
                      borderRadius: BorderRadius.circular(6),
                      image: DecorationImage(
                        image: NetworkImage(playlist.coverUrl),
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  title: Text(
                    playlist.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: isBusy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white54,
                          ),
                        )
                      : const Icon(Icons.chevron_right, color: Colors.white30),
                  onTap: () => _addTo(playlist),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _AddCollectionToPlaylistSheet extends StatefulWidget {
  final String collectionTitle;
  final List<Song> songs;

  const _AddCollectionToPlaylistSheet({
    required this.collectionTitle,
    required this.songs,
  });

  @override
  State<_AddCollectionToPlaylistSheet> createState() =>
      _AddCollectionToPlaylistSheetState();
}

class _AddCollectionToPlaylistSheetState
    extends State<_AddCollectionToPlaylistSheet> {
  final MusicRepository _repository = MusicRepository();

  List<Playlist> _playlists = const [];
  bool _isLoading = true;
  String? _error;
  String? _busyPlaylistId;
  bool _isCreating = false;

  @override
  void initState() {
    super.initState();
    _loadPlaylists();
  }

  Future<void> _loadPlaylists() async {
    try {
      final playlists = await _repository.fetchUserPlaylists();
      if (!mounted) return;
      setState(() {
        _playlists = playlists;
        _isLoading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  void _finish(String message, {bool isError = false}) {
    final navigator = Navigator.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? const Color(0xFF8E1B2A) : null,
      ),
    );
    navigator.pop();
  }

  Future<void> _addTo(Playlist playlist) async {
    setState(() => _busyPlaylistId = playlist.id);

    try {
      for (final song in widget.songs) {
        await _repository.addSongToPlaylist(playlist.id, song.id);
      }
      _finish('Added ${widget.songs.length} tracks to ${playlist.title}');
    } catch (e) {
      if (!mounted) return;
      setState(() => _busyPlaylistId = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Couldn't add tracks to ${playlist.title}"),
          backgroundColor: const Color(0xFF8E1B2A),
        ),
      );
    }
  }

  Future<void> _createAndAdd(String title) async {
    setState(() => _busyPlaylistId = '__new__');

    try {
      final playlist = await _repository.createPlaylist(title);
      for (final song in widget.songs) {
        await _repository.addSongToPlaylist(playlist.id, song.id);
      }
      _finish('Created ${playlist.title} and added ${widget.songs.length} tracks');
    } catch (e) {
      if (!mounted) return;
      setState(() => _busyPlaylistId = null);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e is MusicRepositoryException &&
                    e.message.startsWith('Playlist needs a title')
                ? 'Give the playlist a name first'
                : "Couldn't create that playlist",
          ),
          backgroundColor: const Color(0xFF8E1B2A),
        ),
      );
    }
  }

  Future<String?> _promptForTitle() {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1C1C1E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetContext) => const _NewPlaylistSheet(),
    );
  }

  Future<void> _startNewPlaylist() async {
    setState(() {
      _isCreating = true;
      _busyPlaylistId = '__new__';
    });

    final title = await _promptForTitle();
    if (!mounted) return;

    if (title == null) {
      setState(() {
        _isCreating = false;
        _busyPlaylistId = null;
      });
      return;
    }

    await _createAndAdd(title);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: _isCreating ? 520 : 420,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 16),
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'Add "${widget.collectionTitle}" to Playlist',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(height: 12),
            Flexible(child: _buildBody()),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: Center(child: CircularProgressIndicator(color: Colors.white54)),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _NewPlaylistTile(
          isBusy: _busyPlaylistId == '__new__',
          onPressed: _startNewPlaylist,
        ),
        const Divider(height: 1, color: Colors.white12),
        if (_error != null)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Text(
              "Couldn't load your playlists.",
              style: TextStyle(color: Colors.white54),
            ),
          )
        else if (_playlists.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Text(
              "You don't have any playlists yet — make one above.",
              style: TextStyle(color: Colors.white54),
            ),
          )
        else
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: _playlists.length,
              itemBuilder: (context, index) {
                final playlist = _playlists[index];
                final isBusy = _busyPlaylistId == playlist.id;

                return ListTile(
                  enabled: _busyPlaylistId == null,
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.white10,
                      borderRadius: BorderRadius.circular(6),
                      image: DecorationImage(
                        image: NetworkImage(playlist.coverUrl),
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  title: Text(
                    playlist.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: isBusy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white54,
                          ),
                        )
                      : const Icon(Icons.chevron_right, color: Colors.white30),
                  onTap: () => _addTo(playlist),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _NewPlaylistTile extends StatelessWidget {
  final bool isBusy;
  final VoidCallback onPressed;

  const _NewPlaylistTile({required this.isBusy, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      enabled: !isBusy,
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: Colors.white10,
          borderRadius: BorderRadius.circular(6),
        ),
        child: isBusy
            ? const Padding(
                padding: EdgeInsets.all(11),
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white54,
                ),
              )
            : const Icon(Icons.add, color: Colors.white70, size: 22),
      ),
      title: const Text(
        'New Playlist',
        style: TextStyle(
          color: Colors.white,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      onTap: onPressed,
    );
  }
}

class _NewPlaylistSheet extends StatefulWidget {
  const _NewPlaylistSheet();

  @override
  State<_NewPlaylistSheet> createState() => _NewPlaylistSheetState();
}

class _NewPlaylistSheetState extends State<_NewPlaylistSheet> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _submit() {
    final title = _controller.text.trim();
    if (title.isEmpty) return;
    Navigator.of(context).pop(title);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 20),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'New Playlist',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: TextField(
                controller: _controller,
                focusNode: _focus,
                autofocus: false,
                autocorrect: false,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.done,
                style: const TextStyle(color: Colors.white, fontSize: 15),
                cursorColor: const Color(0xFFFA2D48),
                onSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  hintText: 'Playlist name',
                  hintStyle: const TextStyle(
                    color: Colors.white38,
                    fontSize: 15,
                  ),
                  filled: true,
                  fillColor: Colors.white.withValues(alpha: 0.06),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white70,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextButton(
                      onPressed: _submit,
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFFFA2D48),
                        backgroundColor: Colors.white.withValues(alpha: 0.08),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text('Create'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
