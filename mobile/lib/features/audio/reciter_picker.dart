import 'package:material_ui/material_ui.dart';

import '../../data/audio/quran_audio_catalog.dart';
import '../../data/models/audio.dart';
import '../../data/text.dart';
import '../../l10n/app_localizations.dart';

/// Searchable reciter sheet. Pops with the chosen reciter, or null.
Future<AudioReciter?> showReciterPicker(
  BuildContext context, {
  required AudioReciter selected,
  required AppLocalizations l10n,
}) {
  return showModalBottomSheet<AudioReciter>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _ReciterPickerSheet(selected: selected, l10n: l10n),
  );
}

class _ReciterPickerSheet extends StatefulWidget {
  const _ReciterPickerSheet({required this.selected, required this.l10n});

  final AudioReciter selected;
  final AppLocalizations l10n;

  @override
  State<_ReciterPickerSheet> createState() => _ReciterPickerSheetState();
}

class _ReciterPickerSheetState extends State<_ReciterPickerSheet> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    final scheme = Theme.of(context).colorScheme;
    final query = normalizeArabic(_controller.text);
    final filtered = query.isEmpty
        ? QuranAudioCatalog.reciters
        : QuranAudioCatalog.reciters
              .where(
                (reciter) => normalizeArabic(reciter.matchText).contains(query),
              )
              .toList(growable: false);

    final groups = <String, List<AudioReciter>>{
      l10n.audioReaderMurattal: <AudioReciter>[],
      l10n.audioReaderMujawwad: <AudioReciter>[],
      l10n.audioReaderWarsh: <AudioReciter>[],
    };
    for (final reciter in filtered) {
      final title = switch (reciter.style) {
        'مجوّد' => l10n.audioReaderMujawwad,
        'رواية ورش' => l10n.audioReaderWarsh,
        _ => l10n.audioReaderMurattal,
      };
      groups[title]!.add(reciter);
    }

    return FractionallySizedBox(
      heightFactor: 0.85,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
            child: TextField(
              key: const ValueKey('reciter-search'),
              controller: _controller,
              textInputAction: TextInputAction.search,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: l10n.audioReaderSearchHint,
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                suffixIcon: _controller.text.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          _controller.clear();
                          setState(() {});
                        },
                        icon: const Icon(Icons.close_rounded, size: 18),
                      ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                l10n.audioReaderCount(filtered.length),
                style: TextStyle(fontSize: 10, color: scheme.onSurfaceVariant),
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(top: 4, bottom: 16),
              children: [
                for (final entry in groups.entries) ...[
                  if (entry.value.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
                      child: Text(
                        entry.key,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: scheme.primary,
                        ),
                      ),
                    ),
                    for (final reciter in entry.value)
                      ListTile(
                        key: ValueKey('reciter-option-${reciter.id}'),
                        dense: true,
                        title: Text(
                          reciter.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          reciter.englishName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        trailing: reciter.id == widget.selected.id
                            ? Icon(
                                Icons.check_circle_rounded,
                                size: 18,
                                color: scheme.primary,
                              )
                            : null,
                        onTap: () => Navigator.of(context).pop(reciter),
                      ),
                  ],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
