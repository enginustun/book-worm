import 'package:material_ui/material_ui.dart';

import '../../core/badges/badges.dart';
import '../../l10n/app_localizations.dart';

String badgeName(AppLocalizations l10n, BadgeId id) => switch (id) {
  BadgeId.streak7 => l10n.badgeStreak7,
  BadgeId.streak30 => l10n.badgeStreak30,
  BadgeId.learned100 => l10n.badgeLearned100,
  BadgeId.learned500 => l10n.badgeLearned500,
  BadgeId.goal7 => l10n.badgeGoal7,
  BadgeId.read10h => l10n.badgeRead10h,
  BadgeId.bookFinished => l10n.badgeBookFinished,
  BadgeId.bookMastered => l10n.badgeBookMastered,
  BadgeId.combo20 => l10n.badgeCombo20,
  BadgeId.shelfScan => l10n.badgeShelfScan,
};

String badgeDescription(AppLocalizations l10n, BadgeId id) => switch (id) {
  BadgeId.streak7 => l10n.badgeStreak7Desc,
  BadgeId.streak30 => l10n.badgeStreak30Desc,
  BadgeId.learned100 => l10n.badgeLearned100Desc,
  BadgeId.learned500 => l10n.badgeLearned500Desc,
  BadgeId.goal7 => l10n.badgeGoal7Desc,
  BadgeId.read10h => l10n.badgeRead10hDesc,
  BadgeId.bookFinished => l10n.badgeBookFinishedDesc,
  BadgeId.bookMastered => l10n.badgeBookMasteredDesc,
  BadgeId.combo20 => l10n.badgeCombo20Desc,
  BadgeId.shelfScan => l10n.badgeShelfScanDesc,
};

IconData badgeIcon(BadgeId id) => switch (id) {
  BadgeId.streak7 => Icons.local_fire_department,
  BadgeId.streak30 => Icons.whatshot,
  BadgeId.learned100 => Icons.school,
  BadgeId.learned500 => Icons.workspace_premium,
  BadgeId.goal7 => Icons.track_changes,
  BadgeId.read10h => Icons.auto_stories,
  BadgeId.bookFinished => Icons.menu_book,
  BadgeId.bookMastered => Icons.translate,
  BadgeId.combo20 => Icons.bolt,
  BadgeId.shelfScan => Icons.document_scanner,
};

/// Rozetin rengi (madalya zemini).
Color badgeColor(BadgeId id) => switch (id) {
  BadgeId.streak7 || BadgeId.streak30 => const Color(0xFFF4511E),
  BadgeId.learned100 || BadgeId.learned500 => const Color(0xFF1E88E5),
  BadgeId.goal7 => const Color(0xFF43A047),
  BadgeId.read10h || BadgeId.bookFinished => const Color(0xFF8D6E63),
  BadgeId.bookMastered => const Color(0xFF00897B),
  BadgeId.combo20 => const Color(0xFFFFB300),
  BadgeId.shelfScan => const Color(0xFF7E57C2),
};

/// İlerlemenin yazısı (ör. "4 / 7", okuma saat, kitap yüzde).
String badgeProgressText(BadgeStats s, BadgeId id) {
  final v = s.valueOf(id);
  return switch (id) {
    BadgeId.read10h => '${v ~/ 60} / ${id.target ~/ 60} sa',
    BadgeId.bookMastered => '%$v',
    _ => '${v > id.target ? id.target : v} / ${id.target}',
  };
}

/// Yuvarlak madalya: kazanıldıysa renkli, değilse soluk.
class BadgeMedal extends StatelessWidget {
  const BadgeMedal({
    super.key,
    required this.id,
    required this.earned,
    this.size = 64,
  });

  final BadgeId id;
  final bool earned;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = badgeColor(id);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: earned
            ? RadialGradient(
                colors: [Color.lerp(color, Colors.white, 0.3)!, color],
                center: const Alignment(-0.3, -0.4),
              )
            : null,
        color: earned ? null : scheme.surfaceContainerHighest,
        border: Border.all(
          color: earned
              ? Color.lerp(color, Colors.black, 0.25)!
              : scheme.outlineVariant,
          width: 3,
        ),
        boxShadow: earned
            ? [
                BoxShadow(
                  color: color.withValues(alpha: 0.4),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ]
            : null,
      ),
      child: Icon(
        badgeIcon(id),
        size: size * 0.5,
        color: earned
            ? Colors.white
            : scheme.onSurfaceVariant.withValues(alpha: 0.5),
      ),
    );
  }
}
