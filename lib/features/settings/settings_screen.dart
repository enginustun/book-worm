import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/languages/languages.dart';
import '../../core/settings/app_settings.dart';
import '../../l10n/app_localizations.dart';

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
          _SectionTitle(l10n.developerSection),
          ListTile(
            leading: const Icon(Icons.science_outlined),
            title: Text(l10n.ocrDemo),
            subtitle: Text(l10n.ocrDemoHelp),
            onTap: () => context.push('/ocr-demo'),
          ),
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
