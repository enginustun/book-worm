import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/dictionary/speech.dart';
import '../../core/languages/languages.dart';
import '../../core/settings/app_settings.dart';
import '../../l10n/app_localizations.dart';

String voiceQualityLabel(AppLocalizations l10n, int q) => switch (q) {
  3 => l10n.voiceQualityPremium,
  2 => l10n.voiceQualityEnhanced,
  _ => l10n.voiceQualityDefault,
};

/// Ses seçimi: kitap dilinin yüklü sesleri, kaliteliler önce; her biri
/// dinlenebilir. Premium/Gelişmiş sesler iOS ayarlarından indirilir.
/// [language] verilmezse varsayılan kitap dili.
Future<void> showVoicePicker(BuildContext context, {String? language}) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => _VoicePicker(language: language),
    );

class _VoicePicker extends ConsumerStatefulWidget {
  const _VoicePicker({this.language});

  final String? language;

  @override
  ConsumerState<_VoicePicker> createState() => _VoicePickerState();
}

class _VoicePickerState extends ConsumerState<_VoicePicker> {
  late final String _language = languageByCode(
    widget.language ?? ref.read(settingsProvider).defaultBookLanguage,
  ).visionCode;
  late final Future<List<SpeechVoice>> _voices = Speech.voices(_language);

  void _preview(String? id) {
    final previous = Speech.voiceId;
    Speech.voiceId = id;
    Speech.speak(
      AppLocalizations.of(context).voicePreviewText,
      language: _language,
    ).catchError((_) {});
    Speech.voiceId = previous;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final selected = ref.watch(settingsProvider.select((s) => s.voiceId));
    final controller = ref.read(settingsProvider.notifier);
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.75,
      child: FutureBuilder<List<SpeechVoice>>(
        future: _voices,
        builder: (context, snap) {
          final voices = snap.data ?? const <SpeechVoice>[];
          return ListView(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text(
                  l10n.voiceDownloadHint,
                  style: theme.textTheme.bodySmall,
                ),
              ),
              RadioGroup<String?>(
                groupValue: selected,
                onChanged: controller.setVoice,
                child: Column(
                  children: [
                    RadioListTile<String?>(
                      value: null,
                      title: Text(l10n.voiceAuto),
                      secondary: IconButton(
                        tooltip: l10n.listen,
                        icon: const Icon(Icons.play_arrow),
                        onPressed: () => _preview(null),
                      ),
                    ),
                    if (snap.connectionState == ConnectionState.done &&
                        voices.isEmpty)
                      ListTile(title: Text(l10n.noVoices)),
                    for (final v in voices)
                      RadioListTile<String?>(
                        value: v.id,
                        title: Text(v.name),
                        subtitle: Text(
                          '${voiceQualityLabel(l10n, v.quality)} · ${v.language}',
                        ),
                        secondary: IconButton(
                          tooltip: l10n.listen,
                          icon: const Icon(Icons.play_arrow),
                          onPressed: () => _preview(v.id),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
