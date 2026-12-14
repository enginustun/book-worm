import 'package:material_ui/material_ui.dart';

import '../../core/lookup/book_lookup.dart';
import '../../l10n/app_localizations.dart';

/// Bulunan kitabın diğer baskılarının kapakları; seçilen kapak döner.
/// [title] verilmezse "Diğer kapaklar"; [minCovers]'tan az kapak bulunursa
/// seçecek bir şey yok sayılır.
Future<CoverOption?> showCoverOptions(
  BuildContext context, {
  required String selectedUrl,
  required Future<List<CoverOption>> Function() load,
  String? title,
  int minCovers = 2,
}) => showModalBottomSheet<CoverOption>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (_) => _CoverOptionsSheet(
    selectedUrl: selectedUrl,
    load: load,
    title: title,
    minCovers: minCovers,
  ),
);

class _CoverOptionsSheet extends StatefulWidget {
  const _CoverOptionsSheet({
    required this.selectedUrl,
    required this.load,
    this.title,
    this.minCovers = 2,
  });

  final String selectedUrl;
  final Future<List<CoverOption>> Function() load;
  final String? title;
  final int minCovers;

  @override
  State<_CoverOptionsSheet> createState() => _CoverOptionsSheetState();
}

class _CoverOptionsSheetState extends State<_CoverOptionsSheet> {
  late Future<List<CoverOption>> _covers = widget.load();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.6,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Text(
                widget.title ?? l10n.otherCovers,
                style: theme.textTheme.titleMedium,
              ),
            ),
            Expanded(
              child: FutureBuilder(
                future: _covers,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final covers = snapshot.data;
                  if (covers == null) {
                    return _Message(
                      text: l10n.otherCoversFailed,
                      action: FilledButton.tonal(
                        onPressed: () => setState(() {
                          _covers = widget.load();
                        }),
                        child: Text(l10n.tryAgain),
                      ),
                    );
                  }
                  // Yalnız şu anki kapak varsa seçecek bir şey yoktur.
                  if (covers.length < widget.minCovers) {
                    return _Message(text: l10n.otherCoversNone);
                  }
                  return GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 130,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: 0.56,
                        ),
                    itemCount: covers.length,
                    itemBuilder: (context, i) => _CoverTile(
                      key: ValueKey('cover_option_$i'),
                      cover: covers[i],
                      selected: covers[i].url == widget.selectedUrl,
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CoverTile extends StatelessWidget {
  const _CoverTile({super.key, required this.cover, required this.selected});

  final CoverOption cover;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final label = [
      if (cover.year != null) '${cover.year}',
      cover.source.label,
    ].join(' · ');
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: () => Navigator.pop(context, cover),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    width: 2,
                    color: selected ? colors.primary : Colors.transparent,
                  ),
                ),
                child: Image.network(
                  cover.previewUrl,
                  fit: BoxFit.contain,
                  loadingBuilder: (_, child, progress) => progress == null
                      ? child
                      : const Center(
                          child: SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                  errorBuilder: (_, _, _) => Icon(
                    Icons.broken_image_outlined,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: theme.textTheme.labelSmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text, this.action});

  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(text, textAlign: TextAlign.center),
          if (action != null) ...[const SizedBox(height: 16), action!],
        ],
      ),
    ),
  );
}
