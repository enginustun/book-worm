import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/backup/backup.dart';
import '../../core/backup/card_export.dart';
import '../../core/files/system_files.dart';
import '../../core/providers.dart';

import '../../core/languages/languages.dart';
import '../../core/reminder/reminder.dart';
import '../../core/settings/app_settings.dart';
import '../../core/srs/card_type.dart';
import '../../l10n/app_localizations.dart';
import '../bookshelf/shelf_theme.dart';
import '../reader/reader_sheets.dart';
import 'internet_pin.dart';
import 'storage_section.dart';
import 'voice_picker.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(settingsProvider);
    final controller = ref.read(settingsProvider.notifier);

    final uiOptions = {
      'system': l10n.systemLanguage,
      'tr': 'Türkçe',
      'en': 'English',
    };

    return Scaffold(
      appBar: AppBar(title: Text(l10n.navSettings)),
      body: ListView(
        children: [
          _SectionTitle(l10n.languageSection),
          ListTile(
            leading: const Icon(Icons.language),
            title: Text(l10n.uiLanguage),
            subtitle: Text(
              uiOptions[settings.uiLanguage] ?? settings.uiLanguage,
            ),
            onTap: () => _pick(
              context,
              title: l10n.uiLanguage,
              options: uiOptions,
              selected: settings.uiLanguage,
              onSelected: controller.setUiLanguage,
            ),
          ),
          ListTile(
            leading: const Icon(Icons.menu_book_outlined),
            title: Text(l10n.defaultBookLanguage),
            subtitle: Text(
              languageByCode(settings.defaultBookLanguage).nativeName,
            ),
            onTap: () => _pick(
              context,
              title: l10n.defaultBookLanguage,
              options: {for (final l in bookLanguages) l.code: l.nativeName},
              selected: settings.defaultBookLanguage,
              onSelected: controller.setDefaultBookLanguage,
            ),
          ),
          ListTile(
            leading: const Icon(Icons.translate),
            title: Text(l10n.targetLanguage),
            subtitle: Text(
              '${languageByCode(settings.targetLanguage).nativeName} · ${l10n.targetLanguageHelp}',
            ),
            onTap: () => _pick(
              context,
              title: l10n.targetLanguage,
              options: {for (final l in targetLanguages) l.code: l.nativeName},
              selected: settings.targetLanguage,
              onSelected: controller.setTargetLanguage,
            ),
          ),
          const Divider(),
          // Raf teması bütün uygulamanın ruh halini belirler.
          ListTile(
            key: const ValueKey('app_theme_setting'),
            leading: const Icon(Icons.palette_outlined),
            title: Text(l10n.appTheme),
            subtitle: Text(
              '${shelfThemeLabel(l10n, settings.shelfTheme)} · '
              '${l10n.appThemeHint}',
            ),
            onTap: () async {
              final t = await pickShelfTheme(context, settings.shelfTheme);
              if (t != null) await controller.setShelfTheme(t);
            },
          ),
          const Divider(),
          _SectionTitle(l10n.readingSection),
          ListTile(
            leading: const Icon(Icons.text_format),
            title: Text(l10n.appearance),
            subtitle: Text(l10n.readingDefaultsHelp),
            onTap: () => showAppearanceSheet(context),
          ),
          ListTile(
            key: const ValueKey('voice_setting'),
            leading: const Icon(Icons.record_voice_over_outlined),
            title: Text(l10n.voice),
            subtitle: Text(l10n.voiceHelp),
            onTap: () => showVoicePicker(context),
          ),
          ListTile(
            leading: const Icon(Icons.speed),
            title: Text(l10n.readingRate),
            subtitle: Slider(
              value: settings.readingRate,
              min: 0.5,
              max: 1.3,
              divisions: 8,
              label: '×${settings.readingRate.toStringAsFixed(1)}',
              onChanged: controller.setReadingRate,
            ),
          ),
          const Divider(),
          _SectionTitle(l10n.scanSection),
          SwitchListTile(
            secondary: const Icon(Icons.auto_mode),
            title: Text(l10n.autoCaptureSetting),
            value: settings.autoScan,
            onChanged: controller.setAutoScan,
          ),
          ListTile(
            enabled: settings.autoScan,
            leading: const Icon(Icons.timer_outlined),
            title: Text(l10n.scanSteadiness),
            subtitle: Text(_steadinessLabel(l10n, settings.scanSteadiness)),
            onTap: () => _pick(
              context,
              title: l10n.scanSteadiness,
              options: {
                for (final s in ScanSteadiness.values)
                  s.name: _steadinessLabel(l10n, s),
              },
              selected: settings.scanSteadiness.name,
              onSelected: (v) =>
                  controller.setScanSteadiness(ScanSteadiness.values.byName(v)),
            ),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.auto_stories_outlined),
            title: Text(l10n.spreadScanSetting),
            subtitle: Text(l10n.spreadScanHelp),
            value: settings.spreadScan,
            onChanged: controller.setSpreadScan,
          ),
          SwitchListTile(
            key: const ValueKey('tidy_pages'),
            secondary: const Icon(Icons.crop),
            title: Text(l10n.tidyPages),
            subtitle: Text(l10n.tidyPagesHelp),
            value: settings.tidyPages,
            onChanged: controller.setTidyPages,
          ),
          SwitchListTile(
            secondary: const Icon(Icons.photo_library_outlined),
            title: Text(l10n.keepPageImages),
            subtitle: Text(l10n.keepPageImagesHelp),
            value: settings.keepPageImages,
            onChanged: controller.setKeepPageImages,
          ),
          if (settings.internetFeatures)
            SwitchListTile(
              secondary: const Icon(Icons.travel_explore),
              title: Text(l10n.onlineCoverLookup),
              subtitle: Text(l10n.onlineCoverLookupHelp),
              value: settings.onlineCoverLookup,
              onChanged: controller.setOnlineCoverLookup,
            ),
          if (settings.coverLookupAllowed)
            ListTile(
              key: const ValueKey('google_books_key'),
              leading: const Icon(Icons.key_outlined),
              title: Text(l10n.googleBooksKey),
              subtitle: Text(
                settings.googleBooksKey == null
                    ? l10n.googleBooksKeyNone
                    : l10n.googleBooksKeySaved(
                        _keyEnd(settings.googleBooksKey!),
                      ),
              ),
              onTap: () => showDialog<void>(
                context: context,
                builder: (_) => const _GoogleBooksKeyDialog(),
              ),
            ),
          const Divider(),
          _SectionTitle(l10n.cardsSection),
          ListTile(
            leading: const Icon(Icons.flag_outlined),
            title: Text(l10n.dailyGoal),
            subtitle: Text(l10n.dailyGoalValue(settings.dailyGoal)),
            onTap: () => _pick(
              context,
              title: l10n.dailyGoal,
              options: {
                for (final n in [10, 20, 30, 50, 100])
                  '$n': l10n.dailyGoalValue(n),
              },
              selected: '${settings.dailyGoal}',
              onSelected: (v) => controller.setDailyGoal(int.parse(v)),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.style_outlined),
            title: Text(l10n.studyCardTypes),
            subtitle: Text(
              [
                for (final t in StudyCardType.values)
                  if (settings.studyCardTypes.contains(t))
                    cardTypeLabel(l10n, t),
              ].join(', '),
            ),
            onTap: () => _pickCardTypes(context, ref),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.notifications_outlined),
            title: Text(l10n.dailyReminder),
            subtitle: Text(l10n.dailyReminderHelp),
            value: settings.reminderEnabled,
            onChanged: (on) async {
              if (on && !await Reminder.requestPermission()) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(l10n.reminderPermissionDenied)),
                  );
                }
                return;
              }
              await controller.setReminder(enabled: on);
            },
          ),
          ListTile(
            enabled: settings.reminderEnabled,
            leading: const Icon(Icons.schedule),
            title: Text(l10n.reminderTime),
            subtitle: Text(
              TimeOfDay(
                hour: settings.reminderMinutes ~/ 60,
                minute: settings.reminderMinutes % 60,
              ).format(context),
            ),
            onTap: () async {
              final t = await showTimePicker(
                context: context,
                initialTime: TimeOfDay(
                  hour: settings.reminderMinutes ~/ 60,
                  minute: settings.reminderMinutes % 60,
                ),
              );
              if (t != null) {
                await controller.setReminder(minutes: t.hour * 60 + t.minute);
              }
            },
          ),
          const Divider(),
          _SectionTitle(l10n.internetSection),
          SwitchListTile(
            key: const ValueKey('internet_features'),
            secondary: const Icon(Icons.public),
            title: Text(l10n.internetFeatures),
            subtitle: Text(l10n.internetFeaturesHelp),
            value: settings.internetFeatures,
            onChanged: (v) => setInternetFeaturesWithPin(context, ref, v),
          ),
          if (settings.internetFeatures && settings.internetPin != null)
            ListTile(
              key: const ValueKey('internet_pin_change'),
              leading: const Icon(Icons.pin_outlined),
              title: Text(l10n.internetPinChange),
              onTap: () async {
                final pin = await chooseInternetPin(context);
                if (pin != null) await controller.setInternetPin(pin);
              },
            ),
          const Divider(),
          _SectionTitle(l10n.dataSection),
          ListTile(
            leading: const Icon(Icons.ios_share),
            title: Text(l10n.exportCards),
            subtitle: Text(l10n.exportCardsHelp),
            onTap: () => _exportCards(context, ref),
          ),
          ListTile(
            leading: const Icon(Icons.backup_outlined),
            title: Text(l10n.backup),
            subtitle: Text(l10n.backupHelp),
            onTap: () => _backup(context, ref),
          ),
          ListTile(
            leading: const Icon(Icons.settings_backup_restore),
            title: Text(l10n.restore),
            subtitle: Text(l10n.restoreHelp),
            onTap: () => _restore(context, ref),
          ),
          const Divider(),
          _SectionTitle(l10n.storageSection),
          const StorageSection(),
          const Divider(),
          _SectionTitle(l10n.aboutSection),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: Text(l10n.licenses),
            onTap: () =>
                showLicensePage(context: context, applicationName: 'LingoWorm'),
          ),
        ],
      ),
    );
  }

  Future<void> _exportCards(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final format = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.style_outlined),
              title: Text(l10n.exportAnki),
              subtitle: Text(l10n.exportAnkiHelp),
              onTap: () => Navigator.pop(sheet, 'anki'),
            ),
            ListTile(
              leading: const Icon(Icons.table_chart_outlined),
              title: Text(l10n.exportCsv),
              subtitle: Text(l10n.exportCsvHelp),
              onTap: () => Navigator.pop(sheet, 'csv'),
            ),
          ],
        ),
      ),
    );
    if (format == null) return;
    final db = ref.read(databaseProvider);
    final cards = await db.watchCards().first;
    if (cards.isEmpty) {
      if (context.mounted) _snack(context, l10n.cardsEmptyTitle);
      return;
    }
    final books = {for (final b in await db.watchBooks().first) b.id: b.title};
    final dir = (await getTemporaryDirectory()).path;
    final path = p.join(
      dir,
      format == 'csv' ? 'LingoWorm-kartlar.csv' : 'LingoWorm-anki.txt',
    );
    await File(path).writeAsString(
      format == 'csv' ? cardsToCsv(cards, books) : cardsToAnki(cards),
    );
    await SystemFiles.share(path);
  }

  Future<void> _backup(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(SnackBar(content: Text(l10n.backupPreparing)));
    try {
      final path = await createBackup(
        ref.read(databaseProvider),
        ref.read(appFilesProvider),
        tempDir: (await getTemporaryDirectory()).path,
      );
      messenger.hideCurrentSnackBar();
      await SystemFiles.share(path);
    } catch (e) {
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(SnackBar(content: Text(l10n.backupFailed)));
    }
  }

  Future<void> _restore(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(l10n.restore),
        content: Text(l10n.restoreWarning),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(l10n.restoreChooseFile),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final path = await SystemFiles.pick();
    if (path == null || !context.mounted) return;
    try {
      await stageRestore(path, ref.read(appFilesProvider));
    } on FormatException {
      if (context.mounted) _snack(context, l10n.restoreInvalid);
      return;
    }
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialog) => AlertDialog(
        title: Text(l10n.restoreReadyTitle),
        content: Text(l10n.restoreReady),
      ),
    );
  }

  void _snack(BuildContext context, String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _pick(
    BuildContext context, {
    required String title,
    required Map<String, String> options,
    required String selected,
    required Future<void> Function(String) onSelected,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          child: RadioGroup<String>(
            groupValue: selected,
            onChanged: (v) {
              if (v != null) onSelected(v);
              Navigator.pop(sheetContext);
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                for (final e in options.entries)
                  RadioListTile<String>(value: e.key, title: Text(e.value)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

String cardTypeLabel(AppLocalizations l10n, StudyCardType t) => switch (t) {
  StudyCardType.classic => l10n.cardTypeClassic,
  StudyCardType.reverse => l10n.cardTypeReverse,
  StudyCardType.cloze => l10n.cardTypeCloze,
  StudyCardType.listening => l10n.cardTypeListening,
};

/// Kart türlerini seçme; en az biri açık kalır.
Future<void> _pickCardTypes(BuildContext context, WidgetRef ref) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => Consumer(
        builder: (sheet, ref, _) {
          final l10n = AppLocalizations.of(sheet);
          final selected = ref.watch(
            settingsProvider.select((s) => s.studyCardTypes),
          );
          return SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Text(l10n.studyCardTypesHelp),
                ),
                for (final t in StudyCardType.values)
                  CheckboxListTile(
                    value: selected.contains(t),
                    title: Text(cardTypeLabel(l10n, t)),
                    onChanged: selected.contains(t) && selected.length == 1
                        ? null
                        : (on) => ref
                              .read(settingsProvider.notifier)
                              .setStudyCardTypes(
                                on == true
                                    ? {...selected, t}
                                    : ({...selected}..remove(t)),
                              ),
                  ),
              ],
            ),
          );
        },
      ),
    );

String _steadinessLabel(AppLocalizations l10n, ScanSteadiness s) => switch (s) {
  ScanSteadiness.fast => l10n.steadinessFast,
  ScanSteadiness.normal => l10n.steadinessNormal,
  ScanSteadiness.careful => l10n.steadinessCareful,
};

/// Anahtarın son 4 harfi; çok kısaysa hiç gösterilmez.
String _keyEnd(String key) =>
    key.length < 8 ? '' : key.substring(key.length - 4);

/// Google Books anahtarını yapıştırma ve silme. Kayıtlı anahtar alana
/// doldurulmaz, yalnız son 4 harfi ipucu olarak görünür.
class _GoogleBooksKeyDialog extends ConsumerStatefulWidget {
  const _GoogleBooksKeyDialog();

  @override
  ConsumerState<_GoogleBooksKeyDialog> createState() =>
      _GoogleBooksKeyDialogState();
}

class _GoogleBooksKeyDialogState extends ConsumerState<_GoogleBooksKeyDialog> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _set(String? key) async {
    Navigator.pop(context);
    await ref.read(settingsProvider.notifier).setGoogleBooksKey(key);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final saved = ref.read(settingsProvider).googleBooksKey;
    final empty = _text.text.trim().isEmpty;
    return AlertDialog(
      title: Text(l10n.googleBooksKey),
      content: TextField(
        controller: _text,
        autofocus: true,
        autocorrect: false,
        enableSuggestions: false,
        decoration: InputDecoration(
          hintText: saved == null ? null : '••••${_keyEnd(saved)}',
        ),
        onChanged: (_) => setState(() {}),
        onSubmitted: (v) {
          if (v.trim().isNotEmpty) _set(v);
        },
      ),
      actions: [
        if (saved != null)
          TextButton(onPressed: () => _set(null), child: Text(l10n.delete)),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: empty ? null : () => _set(_text.text),
          child: Text(l10n.save),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
    child: Text(
      text,
      style: Theme.of(context).textTheme.labelLarge
          ?.copyWith(color: Theme.of(context).colorScheme.primary),
    ),
  );
}
