import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/audio/playback_controller.dart';
import '../../data/db/app_database.dart' show AnasheedPlaylistTrack;
import '../../data/models/audio.dart';
import '../../data/repositories/anasheed_playlist_repository.dart';
import '../../l10n/app_localizations.dart';

/// One saved anasheed playlist: play, reorder, remove, rename, delete.
class AnasheedPlaylistPage extends StatefulWidget {
  const AnasheedPlaylistPage({
    super.key,
    required this.playlistId,
    required this.title,
    required this.repository,
    required this.playback,
  });

  final int playlistId;
  final String title;
  final AnasheedPlaylistRepository repository;
  final PlaybackController playback;

  @override
  State<AnasheedPlaylistPage> createState() => _AnasheedPlaylistPageState();
}

class _AnasheedPlaylistPageState extends State<AnasheedPlaylistPage> {
  late String _title = widget.title;
  List<AnasheedPlaylistTrack> _tracks = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final rows = await widget.repository.tracks(widget.playlistId);
    if (!mounted) return;
    setState(() {
      _tracks = rows;
      _loading = false;
    });
  }

  List<AudioTrack> _queue() => [
    for (var index = 0; index < _tracks.length; index++)
      AudioTrack(
        id: 'anasheed:${_tracks[index].trackId}',
        reciterId: 'anasheed',
        reciterName: _tracks[index].creator,
        surah: 0,
        ayah: index + 1,
        surahName: _tracks[index].title,
        url: _tracks[index].audioUrl,
        subtitleOverride: _tracks[index].licence,
      ),
  ];

  Future<void> _play(int index) async {
    if (_tracks.isEmpty) return;
    await widget.playback.playQueue(_queue(), initialIndex: index);
  }

  Future<void> _remove(AnasheedPlaylistTrack row) async {
    await widget.repository.removeTrack(row.id);
    await _load();
  }

  Future<void> _rename() async {
    final l10n = AppLocalizations.of(context)!;
    final controller = TextEditingController(text: _title);
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.anasheedRename),
        content: TextField(
          key: const ValueKey('rename-field'),
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(hintText: l10n.anasheedPlaylistName),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.anasheedCancel),
          ),
          FilledButton(
            key: const ValueKey('rename-save'),
            onPressed: () => Navigator.of(context).pop(controller.text.trim()),
            child: Text(l10n.anasheedSave),
          ),
        ],
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => controller.dispose());
    if (name == null || name.isEmpty || !mounted) return;
    await widget.repository.rename(widget.playlistId, name);
    if (!mounted) return;
    setState(() => _title = name);
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.anasheedDelete),
        content: Text(l10n.anasheedDeleteBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.anasheedCancel),
          ),
          FilledButton(
            key: const ValueKey('playlist-confirm-delete'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.anasheedDelete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final ids = _tracks.map((row) => 'anasheed:${row.trackId}').toSet();
    if (widget.playback.queue.any((track) => ids.contains(track.id))) {
      await widget.playback.stopAndClear();
    }
    await widget.repository.delete(widget.playlistId);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _move(int oldIndex, int newIndex) async {
    if (_tracks.isEmpty) return;
    await widget.repository.move(_tracks[oldIndex].id, newIndex);
    await _load();
  }

  String _duration(AnasheedPlaylistTrack row) {
    final seconds = (row.durationMs / 1000).round();
    if (seconds <= 0) return '';
    final minutes = seconds ~/ 60;
    return '$minutes:${(seconds % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(_title),
        actions: [
          PopupMenuButton<String>(
            key: const ValueKey('playlist-menu'),
            onSelected: (value) {
              if (value == 'rename') _rename();
              if (value == 'delete') _delete();
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'rename', child: Text(l10n.anasheedRename)),
              PopupMenuItem(value: 'delete', child: Text(l10n.anasheedDelete)),
            ],
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.anasheedTrackCount(_tracks.length),
                          style: TextStyle(
                            fontSize: 11,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      FilledButton.icon(
                        key: const ValueKey('playlist-play-all'),
                        onPressed: _tracks.isEmpty ? null : () => _play(0),
                        icon: const Icon(Icons.play_arrow_rounded, size: 18),
                        label: Text(l10n.anasheedPlayAll),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: _tracks.isEmpty
                      ? Center(
                          child: Text(
                            l10n.anasheedEmptyPlaylist,
                            style: TextStyle(color: scheme.onSurfaceVariant),
                          ),
                        )
                      : ReorderableListView.builder(
                          padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
                          itemCount: _tracks.length,
                          onReorderItem: _move,
                          itemBuilder: (context, index) {
                            final row = _tracks[index];
                            return Card(
                              key: ValueKey('playlist-row-${row.id}'),
                              margin: const EdgeInsets.only(bottom: 6),
                              child: ListTile(
                                leading: CircleAvatar(
                                  radius: 16,
                                  backgroundColor: scheme.primary.withValues(
                                    alpha: 0.12,
                                  ),
                                  child: Text(
                                    '${index + 1}',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: scheme.primary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                title: Text(
                                  row.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 13),
                                ),
                                subtitle: Text(
                                  [
                                    if (row.creator.isNotEmpty) row.creator,
                                    if (_duration(row).isNotEmpty)
                                      _duration(row),
                                    row.licenceLabel,
                                  ].join(' · '),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 9,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (row.landingUrl.isNotEmpty)
                                      IconButton(
                                        key: ValueKey('playlist-source-$index'),
                                        tooltip: l10n.anasheedSourceLink,
                                        onPressed: () {
                                          final uri = Uri.tryParse(
                                            row.landingUrl,
                                          );
                                          if (uri == null ||
                                              uri.scheme != 'https' ||
                                              uri.host.isEmpty) {
                                            return;
                                          }
                                          launchUrl(
                                            uri,
                                            mode: LaunchMode.externalApplication,
                                          );
                                        },
                                        icon: const Icon(
                                          Icons.open_in_new_rounded,
                                          size: 18,
                                        ),
                                      ),
                                    IconButton(
                                      key: ValueKey('playlist-remove-$index'),
                                      tooltip: l10n.anasheedRemove,
                                      onPressed: () => _remove(row),
                                      icon: const Icon(
                                        Icons.remove_circle_outline_rounded,
                                        size: 20,
                                      ),
                                    ),
                                    IconButton(
                                      key: ValueKey('playlist-play-$index'),
                                      tooltip: l10n.audioPlay,
                                      onPressed: () => _play(index),
                                      icon: const Icon(
                                        Icons.play_circle_outline_rounded,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}

extension on AnasheedPlaylistTrack {
  String get licenceLabel => switch (licence) {
    'cc0' => 'CC0 1.0',
    'publicdomain' => 'Public Domain Mark 1.0',
    'by' || 'by-sa' => 'CC ${licence.toUpperCase()} $licenceVersion',
    _ => 'ترخيص غير محدد',
  };
}
