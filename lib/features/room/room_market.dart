import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/badges/badges.dart';
import '../../core/settings/app_settings.dart';
import '../../l10n/app_localizations.dart';
import '../bookshelf/shelf_theme.dart';
import 'room_catalog.dart';
import 'room_painter.dart';
import 'room_spots.dart';

String decorName(AppLocalizations l10n, DecorItem i) => switch (i) {
  DecorItem.desk => l10n.decorDesk,
  DecorItem.deskLamp => l10n.decorDeskLamp,
  DecorItem.armchair => l10n.decorArmchair,
  DecorItem.floorLamp => l10n.decorFloorLamp,
  DecorItem.monstera => l10n.decorMonstera,
  DecorItem.ficus => l10n.decorFicus,
  DecorItem.rugWarm => l10n.decorRugWarm,
  DecorItem.rugBlue => l10n.decorRugBlue,
  DecorItem.curtains => l10n.decorCurtains,
  DecorItem.blinds => l10n.decorBlinds,
  DecorItem.poster => l10n.decorPoster,
  DecorItem.wallClock => l10n.decorWallClock,
  DecorItem.trailingPlant => l10n.decorTrailingPlant,
  DecorItem.globe => l10n.decorGlobe,
  DecorItem.smallPlant => l10n.decorSmallPlant,
  DecorItem.shell => l10n.decorShell,
  DecorItem.tableClock => l10n.decorTableClock,
  DecorItem.shelfLights => l10n.decorShelfLights,
  DecorItem.fairyLights => l10n.decorFairyLights,
  DecorItem.chandCrystal => l10n.decorChandCrystal,
  DecorItem.chandGlobes => l10n.decorChandGlobes,
  DecorItem.chandSputnik => l10n.decorChandSputnik,
  DecorItem.chandLantern => l10n.decorChandLantern,
  DecorItem.chandRing => l10n.decorChandRing,
  DecorItem.chandRattan => l10n.decorChandRattan,
  DecorItem.chandLinear => l10n.decorChandLinear,
  DecorItem.chandCluster => l10n.decorChandCluster,
  DecorItem.chandDrum => l10n.decorChandDrum,
  DecorItem.chandCage => l10n.decorChandCage,
};

String floorName(AppLocalizations l10n, FloorStyle f) => switch (f) {
  FloorStyle.oak => l10n.floorOak,
  FloorStyle.walnut => l10n.floorWalnut,
  FloorStyle.herringbone => l10n.floorHerringbone,
  FloorStyle.greyTile => l10n.floorGreyTile,
  FloorStyle.marble => l10n.floorMarble,
  FloorStyle.checker => l10n.floorChecker,
  FloorStyle.terracotta => l10n.floorTerracotta,
};

String decorWhere(AppLocalizations l10n, DecorKind k) => switch (k) {
  DecorKind.desk => l10n.roomWhereDesk,
  DecorKind.floor => l10n.roomWhereFloor,
  DecorKind.seat => l10n.roomWhereSeat,
  DecorKind.rug => l10n.roomWhereRug,
  DecorKind.window => l10n.roomWhereWindow,
  DecorKind.wall => l10n.roomWhereWall,
  DecorKind.small => l10n.roomWhereSmall,
  DecorKind.shelfLights => l10n.roomWhereShelfLights,
  DecorKind.fairyLights => l10n.roomWhereFairy,
  DecorKind.chandelier => l10n.roomWhereCeiling,
};

/// Marketi açar. Satın alınan ya da yeri değiştirilecek eşyayı döndürür:
/// oda onun için yer işaretlerini gösterir.
Future<DecorItem?> showRoomMarket(BuildContext context) =>
    showModalBottomSheet<DecorItem>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.75,
        maxChildSize: 0.95,
        builder: (context, scroll) => RoomMarket(scroll: scroll),
      ),
    );

String caseName(AppLocalizations l10n, CaseModel m) => switch (m) {
  CaseModel.classic => l10n.caseClassic,
  CaseModel.thin => l10n.caseThin,
  CaseModel.short => l10n.caseShort,
  CaseModel.wall => l10n.caseWall,
  CaseModel.tall => l10n.caseTall,
  CaseModel.wide => l10n.caseWide,
  CaseModel.glass => l10n.caseGlass,
};

String caseHint(AppLocalizations l10n, CaseModel m) => switch (m) {
  CaseModel.classic => l10n.caseClassicHint,
  CaseModel.thin => l10n.caseThinHint,
  CaseModel.short => l10n.caseShortHint,
  CaseModel.wall => l10n.caseWallHint,
  CaseModel.tall => l10n.caseTallHint,
  CaseModel.wide => l10n.caseWideHint,
  CaseModel.glass => l10n.caseGlassHint,
};

String finishName(AppLocalizations l10n, CaseFinish f) => switch (f) {
  CaseFinish.oak => l10n.finishOak,
  CaseFinish.walnut => l10n.finishWalnut,
  CaseFinish.white => l10n.finishWhite,
  CaseFinish.black => l10n.finishBlack,
  CaseFinish.sage => l10n.finishSage,
  CaseFinish.navy => l10n.finishNavy,
  CaseFinish.rose => l10n.finishRose,
};

String sectionName(AppLocalizations l10n, DecorSection s) => switch (s) {
  DecorSection.furniture => l10n.roomSecFurniture,
  DecorSection.lighting => l10n.roomSecLighting,
  DecorSection.plants => l10n.roomSecPlants,
  DecorSection.window => l10n.roomSecWindow,
  DecorSection.wall => l10n.roomSecWall,
  DecorSection.caseDecor => l10n.roomSecCaseDecor,
};

/// Dekorasyon marketi: iki sekme. "Kitaplık": kitaplık modelleri, renkleri
/// ve kitaplığa konan süsler/ışıklar. "Oda": mobilya, aydınlatma, bitki,
/// pencere ve duvar eşyaları. Jetonla alınır; eşya odada yeri seçilerek
/// konur, depoya kaldırılır (yine sende kalır).
class RoomMarket extends ConsumerWidget {
  const RoomMarket({super.key, this.scroll});

  final ScrollController? scroll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(settingsProvider);
    final room = RoomState.decode(settings.room, legacySpot: legacySpot);
    final stats = ref.watch(badgeStatsProvider);
    final earned = stats == null ? startingCoins : earnedCoins(stats);
    final balance = room.balance(earned);
    final theme = Theme.of(context);
    void save(RoomState s) =>
        ref.read(settingsProvider.notifier).setRoom(s.encode());
    final ctx = _MarketCtx(
      l10n: l10n,
      room: room,
      earned: earned,
      balance: balance,
      save: save,
      wood: finishStyle(room.finish),
    );

    Widget header() => Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(l10n.roomMarket, style: theme.textTheme.titleLarge),
              ),
              Icon(Icons.toll, color: theme.colorScheme.primary),
              const SizedBox(width: 6),
              Text(
                l10n.roomCoins(balance),
                key: const ValueKey('room_balance'),
                style: theme.textTheme.titleMedium,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(l10n.roomCoinsHelp, style: theme.textTheme.bodySmall),
        ],
      ),
    );

    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          header(),
          TabBar(
            tabs: [
              Tab(
                key: const ValueKey('market_tab_cases'),
                text: l10n.roomMarketCases,
              ),
              Tab(
                key: const ValueKey('market_tab_room'),
                text: l10n.roomMarketRoom,
              ),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                _MarketList(
                  ctx: ctx,
                  sections: [
                    _Section(l10n.roomSecModels, [
                      for (final m in CaseModel.values) _CaseTile(ctx, m),
                    ]),
                    _Section(l10n.roomSecFinishes, [
                      for (final f in CaseFinish.values) _FinishTile(ctx, f),
                    ]),
                    _Section(l10n.roomSecCaseDecor, [
                      for (final i in DecorItem.values)
                        if (i.section == DecorSection.caseDecor)
                          _DecorTile(ctx, i),
                    ]),
                  ],
                ),
                _MarketList(
                  ctx: ctx,
                  sections: [
                    for (final sec in DecorSection.values)
                      if (sec != DecorSection.caseDecor)
                        _Section(sectionName(l10n, sec), [
                          for (final i in DecorItem.values)
                            if (i.section == sec) _DecorTile(ctx, i),
                        ]),
                    _Section(l10n.roomSecFloors, [
                      for (final f in FloorStyle.values) _FloorTile(ctx, f),
                    ]),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MarketCtx {
  const _MarketCtx({
    required this.l10n,
    required this.room,
    required this.earned,
    required this.balance,
    required this.save,
    required this.wood,
  });

  final AppLocalizations l10n;
  final RoomState room;
  final int earned;
  final int balance;
  final void Function(RoomState) save;
  final ShelfStyle wood;
}

class _Section {
  const _Section(this.title, this.tiles);

  final String title;
  final List<Widget> tiles;
}

class _MarketList extends StatelessWidget {
  const _MarketList({required this.ctx, required this.sections});

  final _MarketCtx ctx;
  final List<_Section> sections;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return CustomScrollView(
      slivers: [
        for (final sec in sections) ...[
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            sliver: SliverToBoxAdapter(
              child: Text(sec.title, style: theme.textTheme.titleMedium),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 200,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.62,
              ),
              delegate: SliverChildListDelegate(sec.tiles),
            ),
          ),
        ],
        SliverToBoxAdapter(
          child: SizedBox(height: 16 + MediaQuery.paddingOf(context).bottom),
        ),
      ],
    );
  }
}

/// Market kartının ortak çerçevesi: önizleme, ad, alt satır, eylem.
class _Tile extends StatelessWidget {
  const _Tile({
    required this.preview,
    required this.title,
    required this.subtitle,
    required this.action,
    this.mark = false,
  });

  final Widget preview;
  final String title;
  final String subtitle;
  final Widget action;
  final bool mark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card.outlined(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: const Color(0xFFEDE6DB),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    preview,
                    if (mark)
                      const Align(
                        alignment: Alignment.topRight,
                        child: Padding(
                          padding: EdgeInsets.all(4),
                          child: Icon(
                            Icons.check_circle,
                            size: 20,
                            color: Color(0xFF3E8E41),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: theme.textTheme.titleSmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              subtitle,
              style: theme.textTheme.bodySmall,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 6),
            action,
          ],
        ),
      ),
    );
  }
}

Widget _buyButton(_MarketCtx c, Key key, int price, VoidCallback onBuy) =>
    FilledButton.tonalIcon(
      key: key,
      icon: const Icon(Icons.toll, size: 18),
      label: Text(c.l10n.roomBuy(price)),
      onPressed: c.balance < price ? null : onBuy,
    );

Widget _useButton(_MarketCtx c, Key key, bool active, VoidCallback onUse) =>
    active
    ? OutlinedButton(key: key, onPressed: null, child: Text(c.l10n.roomInUse))
    : FilledButton(key: key, onPressed: onUse, child: Text(c.l10n.roomUse));

class _CaseTile extends StatelessWidget {
  const _CaseTile(this.c, this.model);

  final _MarketCtx c;
  final CaseModel model;

  @override
  Widget build(BuildContext context) {
    final owned = c.room.cases.contains(model);
    final active = c.room.model == model;
    return _Tile(
      preview: CustomPaint(painter: CaseThumbPainter(model, c.room.finish)),
      title: caseName(c.l10n, model),
      subtitle: caseHint(c.l10n, model),
      mark: active,
      action: owned
          ? _useButton(
              c,
              ValueKey('case_use_${model.name}'),
              active,
              () => c.save(c.room.useCase(model)),
            )
          : _buyButton(c, ValueKey('case_buy_${model.name}'), model.price, () {
              final next = c.room.buyCase(model, c.earned);
              if (next != null) c.save(next);
            }),
    );
  }
}

class _FinishTile extends StatelessWidget {
  const _FinishTile(this.c, this.finish);

  final _MarketCtx c;
  final CaseFinish finish;

  @override
  Widget build(BuildContext context) {
    final owned = c.room.finishes.contains(finish);
    final active = c.room.finish == finish;
    return _Tile(
      preview: CustomPaint(
        painter: CaseThumbPainter(CaseModel.classic, finish),
      ),
      title: finishName(c.l10n, finish),
      subtitle: '',
      mark: active,
      action: owned
          ? _useButton(
              c,
              ValueKey('finish_use_${finish.name}'),
              active,
              () => c.save(c.room.useFinish(finish)),
            )
          : _buyButton(
              c,
              ValueKey('finish_buy_${finish.name}'),
              finish.price,
              () {
                final next = c.room.buyFinish(finish, c.earned);
                if (next != null) c.save(next);
              },
            ),
    );
  }
}

class _FloorTile extends StatelessWidget {
  const _FloorTile(this.c, this.style);

  final _MarketCtx c;
  final FloorStyle style;

  @override
  Widget build(BuildContext context) {
    final owned = c.room.floors.contains(style);
    final active = c.room.floor == style;
    return _Tile(
      preview: CustomPaint(painter: FloorThumbPainter(style)),
      title: floorName(c.l10n, style),
      subtitle: '',
      mark: active,
      action: owned
          ? _useButton(
              c,
              ValueKey('floor_use_${style.name}'),
              active,
              () => c.save(c.room.useFloor(style)),
            )
          : _buyButton(c, ValueKey('floor_buy_${style.name}'), style.price, () {
              final next = c.room.buyFloor(style, c.earned);
              if (next != null) c.save(next);
            }),
    );
  }
}

class _DecorTile extends StatelessWidget {
  const _DecorTile(this.c, this.item);

  final _MarketCtx c;
  final DecorItem item;

  @override
  Widget build(BuildContext context) {
    final room = c.room, l10n = c.l10n;
    final owned = room.owned.contains(item);
    final placed = room.isPlaced(item);
    // Tek yeri olanlar (halı, perde, ışıklar) seçmeden konur.
    final single = switch (item.kind) {
      DecorKind.desk ||
      DecorKind.rug ||
      DecorKind.window ||
      DecorKind.shelfLights ||
      DecorKind.fairyLights => legacySpot(item),
      _ => null,
    };
    void putOrPick(RoomState s) {
      if (single != null) {
        c.save(s.place(item, single));
      } else {
        c.save(s);
        Navigator.pop(context, item);
      }
    }

    final Widget action;
    if (!owned) {
      action = _buyButton(c, ValueKey('room_buy_${item.name}'), item.price, () {
        final next = room.buy(item, c.earned);
        if (next != null) putOrPick(next);
      });
    } else if (!placed) {
      action = FilledButton(
        key: ValueKey('room_place_${item.name}'),
        onPressed: () => putOrPick(room),
        child: Text(l10n.roomPlace),
      );
    } else {
      action = Row(
        children: [
          Expanded(
            child: OutlinedButton(
              key: ValueKey('room_store_${item.name}'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 4),
              ),
              onPressed: () => c.save(room.store(item)),
              child: Text(l10n.roomStore),
            ),
          ),
          if (single == null) ...[
            const SizedBox(width: 6),
            IconButton.filledTonal(
              key: ValueKey('room_move_${item.name}'),
              tooltip: l10n.roomMove,
              onPressed: () => Navigator.pop(context, item),
              icon: const Icon(Icons.open_with),
            ),
          ],
        ],
      );
    }
    return _Tile(
      preview: CustomPaint(painter: DecorThumbPainter(item, c.wood)),
      title: decorName(l10n, item),
      subtitle: decorWhere(l10n, item.kind),
      mark: placed,
      action: action,
    );
  }
}
