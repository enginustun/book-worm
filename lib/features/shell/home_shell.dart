import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../core/settings/app_settings.dart';
import '../bookshelf/shelf_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/books_icon.dart';

/// Alt menülü ana iskelet: Kitaplık, Kartlar, Ayarlar.
class HomeShell extends ConsumerWidget {
  const HomeShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final due = ref.watch(dueCountProvider).value ?? 0;
    // Kitaplık raf görünümündeyken alt menü rafın ahşabından.
    final (view, shelfTheme) = ref.watch(
      settingsProvider.select((s) => (s.libraryView, s.shelfTheme)),
    );
    final onShelf =
        shell.currentIndex == 0 &&
        (view == LibraryView.shelf || view == LibraryView.room);
    final base = Theme.of(context);
    void go(int i) =>
        shell.goBranch(i, initialLocation: i == shell.currentIndex);
    Widget badge(Widget icon) =>
        Badge(isLabelVisible: due > 0, label: Text('$due'), child: icon);
    final items = [
      (
        const BooksIcon(),
        const BooksIcon(filled: true),
        l10n.navLibrary,
        false,
      ),
      (
        const Icon(Icons.style_outlined),
        const Icon(Icons.style),
        l10n.navCards,
        true,
      ),
      (
        const Icon(Icons.settings_outlined),
        const Icon(Icons.settings),
        l10n.navSettings,
        false,
      ),
    ];
    final navRow = SizedBox(
      height: 60,
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++)
            Expanded(
              child: _NavItem(
                key: ValueKey('nav_$i'),
                icon: items[i].$4 ? badge(items[i].$1) : items[i].$1,
                selectedIcon: items[i].$4 ? badge(items[i].$2) : items[i].$2,
                label: items[i].$3,
                selected: shell.currentIndex == i,
                onTap: () => go(i),
              ),
            ),
        ],
      ),
    );
    return Scaffold(
      // İçerik menünün arkasına uzanır (raf menünün arkasından görünür);
      // kaydırılan listeler alttan menü kadar boşluk bırakır.
      extendBody: true,
      // Rafta arama klavyesi açılınca raflar küçülmesin.
      resizeToAvoidBottomInset: !onShelf,
      body: shell,
      // Yüzen, ince alt menü: ev çubuğunun hemen üstünde, simgeler normal
      // boyda, seçilinin adı simgenin yanında.
      bottomNavigationBar: AnimatedTheme(
        data: onShelf ? shelfUiTheme(base, shelfTheme) : base,
        child: SafeArea(
          minimum: const EdgeInsets.only(bottom: 8),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 0),
            child: Material(
              elevation: onShelf ? 6 : 3,
              shadowColor: Colors.black45,
              color: (onShelf ? shelfUiTheme(base, shelfTheme) : base)
                  .colorScheme
                  .surfaceContainer,
              shape: const StadiumBorder(),
              clipBehavior: Clip.antiAlias,
              child: onShelf
                  ? ShelfWood(
                      key: const ValueKey('shelf_nav_bar'),
                      style: shelfStyle(shelfTheme),
                      child: navRow,
                    )
                  : navRow,
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    super.key,
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final Widget icon;
  final Widget selectedIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = selected
        ? scheme.onSecondaryContainer
        : scheme.onSurfaceVariant;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: ShapeDecoration(
              shape: const StadiumBorder(),
              color: selected ? scheme.secondaryContainer : Colors.transparent,
            ),
            child: IconTheme(
              data: IconThemeData(color: color, size: 24),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  selected ? selectedIcon : icon,
                  if (selected) ...[
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: color,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
