import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/settings/app_settings.dart';

/// [child] yalnız ayarlarda internet özellikleri açıksa görünür (bkz.
/// `AppSettings.internetFeatures`).
class InternetOnly extends ConsumerWidget {
  const InternetOnly({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      ref.watch(settingsProvider.select((s) => s.internetFeatures))
      ? child
      : const SizedBox.shrink();
}
