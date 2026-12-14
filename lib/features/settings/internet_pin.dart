import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/settings/app_settings.dart';
import '../../l10n/app_localizations.dart';

/// İnternet özelliklerini açar ya da kapatır. Kapatmak serbesttir; PIN
/// yoksa önce belirlenir. Yeniden açmak için PIN sorulur (çocuk kendi
/// başına açamasın).
Future<void> setInternetFeaturesWithPin(
  BuildContext context,
  WidgetRef ref,
  bool on,
) async {
  final controller = ref.read(settingsProvider.notifier);
  final pin = ref.read(settingsProvider).internetPin;
  if (on) {
    if (pin != null) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (_) => InternetPinDialog(expected: pin),
      );
      if (ok != true) return;
    }
    await controller.setInternetFeatures(true);
    return;
  }
  if (pin == null) {
    final chosen = await chooseInternetPin(context);
    if (chosen == null) return;
    await controller.setInternetPin(chosen);
  }
  await controller.setInternetFeatures(false);
}

/// Yeni PIN ister (iki kez); vazgeçilirse null.
Future<String?> chooseInternetPin(BuildContext context) => showDialog<String>(
  context: context,
  builder: (_) => const InternetPinDialog(),
);

/// [expected] verilmişse PIN'i sorar ve doğruysa true döner; verilmemişse
/// yeni PIN'i iki kez yazdırıp döner.
class InternetPinDialog extends StatefulWidget {
  const InternetPinDialog({super.key, this.expected});

  final String? expected;

  @override
  State<InternetPinDialog> createState() => _InternetPinDialogState();
}

class _InternetPinDialogState extends State<InternetPinDialog> {
  final _pin = TextEditingController();
  final _repeat = TextEditingController();
  String? _error;

  bool get _choosing => widget.expected == null;

  @override
  void dispose() {
    _pin.dispose();
    _repeat.dispose();
    super.dispose();
  }

  bool get _valid =>
      RegExp(r'^\d{4,8}$').hasMatch(_pin.text) &&
      (!_choosing || _repeat.text.isNotEmpty);

  void _submit() {
    if (!_valid) return;
    final l10n = AppLocalizations.of(context);
    if (!_choosing) {
      if (_pin.text == widget.expected) {
        Navigator.pop(context, true);
      } else {
        _pin.clear();
        setState(() => _error = l10n.internetPinWrong);
      }
      return;
    }
    if (_pin.text != _repeat.text) {
      _repeat.clear();
      setState(() => _error = l10n.internetPinMismatch);
      return;
    }
    Navigator.pop(context, _pin.text);
  }

  Widget _field(TextEditingController c, String label, {bool focus = false}) =>
      TextField(
        controller: c,
        autofocus: focus,
        obscureText: true,
        keyboardType: TextInputType.number,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(8),
        ],
        decoration: InputDecoration(labelText: label),
        onChanged: (_) => setState(() => _error = null),
        onSubmitted: (_) => _submit(),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(_choosing ? l10n.internetPinSet : l10n.internetPinEnter),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_choosing) Text(l10n.internetPinSetHelp),
          _field(_pin, l10n.internetPinLabel, focus: true),
          if (_choosing) _field(_repeat, l10n.internetPinRepeat),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(
              _error!,
              key: const ValueKey('internet_pin_error'),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: _valid ? _submit : null,
          child: Text(_choosing ? l10n.save : l10n.ok),
        ),
      ],
    );
  }
}
