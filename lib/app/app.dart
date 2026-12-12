import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/reminder/reminder.dart';
import '../core/settings/app_settings.dart';
import '../core/theme/app_mood.dart';
import '../features/badges/badge_watcher.dart';
import '../l10n/app_localizations.dart';
import 'router.dart';

class BookWormApp extends ConsumerWidget {
  const BookWormApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uiLanguage = ref.watch(settingsProvider.select((s) => s.uiLanguage));
    // Raf teması uygulamanın genel ruh halini belirler.
    final mood = ref.watch(settingsProvider.select((s) => s.shelfTheme));
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      scrollBehavior: const _AppScrollBehavior(),
      theme: moodTheme(mood),
      themeAnimationDuration: const Duration(milliseconds: 350),
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) =>
          ReminderSync(child: BadgeWatcher(child: child!)),
      // 'system' iken cihaz dili izlenir (tr/en, diğerlerinde tr).
      locale: uiLanguage == 'system' ? null : Locale(uiLanguage),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      localeResolutionCallback: (device, supported) => supported.firstWhere(
        (l) => l.languageCode == device?.languageCode,
        orElse: () => const Locale('tr'),
      ),
    );
  }
}

/// Dikey kaydırılabilir her alanda kaydırırken kaydırma çubuğu görünür.
/// (Uzun metin sayfalarında ayrıca hep görünür, bkz. AlwaysScrollbar.)
class _AppScrollBehavior extends MaterialScrollBehavior {
  const _AppScrollBehavior();

  @override
  Widget buildScrollbar(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    if (axisDirectionToAxis(details.direction) != Axis.vertical) return child;
    return Scrollbar(controller: details.controller, child: child);
  }
}
