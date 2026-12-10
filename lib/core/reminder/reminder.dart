import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../db/database.dart';
import '../providers.dart';
import '../settings/app_settings.dart';

/// Yerel bildirim kanalı (ios/Runner/ReminderPlugin.swift).
class Reminder {
  static const _channel = MethodChannel('bookworm/reminder');

  static Future<bool> requestPermission() async {
    try {
      return await _channel.invokeMethod<bool>('requestPermission') ?? false;
    } on MissingPluginException {
      return false;
    }
  }

  static Future<void> schedule(List<ReminderItem> items) async {
    try {
      await _channel.invokeMethod('schedule', {
        'items': [
          for (final i in items)
            {
              'id': i.id,
              'at': i.at.millisecondsSinceEpoch,
              'title': i.title,
              'body': i.body,
            },
        ],
      });
    } on MissingPluginException {
      // Testlerde yerel kanal yok.
    }
  }

  static Future<void> cancel() async {
    try {
      await _channel.invokeMethod('cancel');
    } on MissingPluginException {
      // Testlerde yerel kanal yok.
    }
  }
}

class ReminderItem {
  const ReminderItem(this.id, this.at, this.title, this.body);

  final String id;
  final DateTime at;
  final String title;
  final String body;
}

/// Bugün çalışılan kart sayısı.
int reviewedToday(List<VocabCard> cards, DateTime now) => cards
    .where(
      (c) =>
          c.lastReviewedAt != null &&
          DateUtils.isSameDay(c.lastReviewedAt, now),
    )
    .length;

/// Önümüzdeki 7 günün hatırlatmaları: her gün o güne kadar tekrarı gelen
/// kart sayısıyla. Kart yoksa ya da bugünün hedefi tamamlandıysa o gün
/// bildirim yok.
List<ReminderItem> planReminders({
  required List<VocabCard> cards,
  required AppSettings settings,
  required AppLocalizations l10n,
  required DateTime now,
}) {
  final items = <ReminderItem>[];
  final today = DateTime(now.year, now.month, now.day);
  for (var d = 0; d < 7; d++) {
    final day = today.add(Duration(days: d));
    final at = day.add(Duration(minutes: settings.reminderMinutes));
    if (!at.isAfter(now)) continue;
    final endOfDay = day.add(const Duration(days: 1));
    final due = cards
        .where((c) => c.dueAt == null || c.dueAt!.isBefore(endOfDay))
        .length;
    if (due == 0) continue;
    if (d == 0 && reviewedToday(cards, now) >= settings.dailyGoal) continue;
    items.add(
      ReminderItem(
        '${day.year}-${day.month}-${day.day}',
        at,
        l10n.reminderTitle,
        l10n.reminderBody(due),
      ),
    );
  }
  return items;
}

/// Uygulama arka plana geçince ve ayar değişince hatırlatmaları yeniden
/// kurar; böylece bildirimdeki kart sayısı güncel kalır.
class ReminderSync extends ConsumerStatefulWidget {
  const ReminderSync({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<ReminderSync> createState() => _ReminderSyncState();
}

class _ReminderSyncState extends ConsumerState<ReminderSync>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) _sync();
  }

  Future<void> _sync() async {
    final settings = ref.read(settingsProvider);
    if (!settings.reminderEnabled) {
      await Reminder.cancel();
      return;
    }
    final l10n = AppLocalizations.of(context);
    final cards = await ref.read(databaseProvider).watchCards().first;
    await Reminder.schedule(
      planReminders(
        cards: cards,
        settings: settings,
        l10n: l10n,
        now: DateTime.now(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(
      settingsProvider.select(
        (s) => (s.reminderEnabled, s.reminderMinutes, s.dailyGoal),
      ),
      (_, _) => _sync(),
    );
    return widget.child;
  }
}
