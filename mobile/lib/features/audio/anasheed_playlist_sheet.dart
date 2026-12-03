import 'package:material_ui/material_ui.dart';

import '../../data/audio/anasheed_catalog.dart';
import '../../data/db/app_database.dart';
import '../../data/repositories/anasheed_playlist_repository.dart';
import '../../l10n/app_localizations.dart';

/// Horizontal playlist chips shown above the anasheed search field.
class AnasheedPlaylistsSection extends StatelessWidget {
  const AnasheedPlaylistsSection({
    super.key,
    required this.playlists,
    required this.l10n,
    required this.onOpen,
    required this.onCreate,
  });

  final List<AnasheedPlaylist> playlists;
  final AppLocalizations l10n;
  final ValueChanged<AnasheedPlaylist> onOpen;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: 46,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        children: [
          for (final playlist in playlists)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 6),
              child: ActionChip(
                key: ValueKey('anasheed-playlist-${playlist.id}'),
                avatar: Icon(
                  Icons.queue_music_rounded,
                  size: 16,
                  color: scheme.primary,
                ),
                label: Text(
                  playlist.name,
                  style: const TextStyle(fontSize: 11),
                ),
                onPressed: () => onOpen(playlist),
              ),
            ),
          ActionChip(
            key: const ValueKey('anasheed-new-playlist'),
            avatar: Icon(Icons.add_rounded, size: 16, color: scheme.primary),
            label: Text(
              l10n.anasheedNewPlaylist,
              style: const TextStyle(fontSize: 11),
            ),
            onPressed: onCreate,
          ),
        ],
      ),
    );
  }
}

/// Sheet that saves [track] into an existing or new playlist.
Future<bool> showAddToPlaylistSheet(
  BuildContext context, {
  required AnasheedTrack track,
  required AnasheedPlaylistRepository repository,
  required AppLocalizations l10n,
}) async {
  final added = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _AddToPlaylistSheet(
      track: track,
      repository: repository,
      l10n: l10n,
    ),
  );
  return added ?? false;
}

class _AddToPlaylistSheet extends StatefulWidget {
  const _AddToPlaylistSheet({
    required this.track,
    required this.repository,
    required this.l10n,
  });

  final AnasheedTrack track;
  final AnasheedPlaylistRepository repository;
  final AppLocalizations l10n;

  @override
  State<_AddToPlaylistSheet> createState() => _AddToPlaylistSheetState();
}

class _AddToPlaylistSheetState extends State<_AddToPlaylistSheet> {
  final TextEditingController _name = TextEditingController();
  List<AnasheedPlaylist> _playlists = const [];
  bool _creating = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final rows = await widget.repository.playlists();
    if (!mounted) return;
    setState(() => _playlists = rows);
  }

  Future<void> _saveTo(int playlistId) async {
    await widget.repository.addTrack(playlistId, widget.track);
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  Future<void> _createAndSave() async {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    final id = await widget.repository.create(name);
    await _saveTo(id);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.anasheedAddToPlaylist,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            widget.track.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 8),
          for (final playlist in _playlists)
            ListTile(
              key: ValueKey('playlist-option-${playlist.id}'),
              dense: true,
              leading: Icon(
                Icons.queue_music_rounded,
                size: 18,
                color: scheme.primary,
              ),
              title: Text(
                playlist.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              onTap: () => _saveTo(playlist.id),
            ),
          if (_creating)
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const ValueKey('playlist-name'),
                    controller: _name,
                    autofocus: true,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: l10n.anasheedPlaylistName,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  key: const ValueKey('playlist-save'),
                  onPressed: _name.text.trim().isEmpty ? null : _createAndSave,
                  child: Text(l10n.anasheedSave),
                ),
              ],
            )
          else
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                key: const ValueKey('playlist-create'),
                onPressed: () => setState(() => _creating = true),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(l10n.anasheedNewPlaylist),
              ),
            ),
        ],
      ),
    );
  }
}
