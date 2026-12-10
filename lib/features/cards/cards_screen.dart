import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../widgets/empty_state.dart';

/// Öğrenme kartları (Aşama 7). Şimdilik boş durum.
class CardsScreen extends StatelessWidget {
  const CardsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.navCards)),
      body: EmptyState(
        icon: Icons.style_outlined,
        title: l10n.cardsEmptyTitle,
        message: l10n.cardsEmptyMessage,
      ),
    );
  }
}
