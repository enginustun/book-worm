import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/badges/badges.dart';
import '../../core/db/database.dart';
import '../../core/settings/app_settings.dart';
import '../../l10n/app_localizations.dart';
import '../bookshelf/bookshelf_view.dart';
import '../bookshelf/shelf_depth.dart';
import '../bookshelf/shelf_layout.dart';
import '../bookshelf/shelf_theme.dart';
import 'outside_painter.dart';
import 'room_catalog.dart';
import 'room_market.dart';
import 'room_painter.dart';
import 'room_scene.dart';
import 'room_spots.dart';
import 'sun.dart';
import 'weather.dart';
import 'weather_service.dart';

/// Odanın saati: gerçek saat ya da kullanıcının denediği saat.
class RoomClock {
  const RoomClock({this.minutes, this.playing = false, this.lamps});

  /// Denenen saat (gece yarısından dakika); null: şu an.
  final double? minutes;

  /// Bir gün 24 saniyede oynatılıyor.
  final bool playing;

  /// null: lambalar hava kararınca kendiliğinden yanar.
  final bool? lamps;

  DateTime at(DateTime now) => minutes == null
      ? now
      : DateTime(
          now.year,
          now.month,
          now.day,
        ).add(Duration(seconds: (minutes! * 60).round()));

  RoomClock copyWith({
    double? Function()? minutes,
    bool? playing,
    bool? Function()? lamps,
  }) => RoomClock(
    minutes: minutes == null ? this.minutes : minutes(),
    playing: playing ?? this.playing,
    lamps: lamps == null ? this.lamps : lamps(),
  );
}

/// Odada kitaplığa yakınlaşıldı mı. Yakınken kitaplık düzenlenebilir ve
/// üst çubukta raf düğmeleri (arama, raftan ekle, raf menüsü) görünür.
class RoomShelfOpen extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool v) => state = v;
}

final roomShelfOpenProvider = NotifierProvider<RoomShelfOpen, bool>(
  RoomShelfOpen.new,
);

/// Oda görünümü: pencere kenarında kitaplık, gün boyu değişen ışık ve
/// marketten alınan eşyalar. Kitaplık, raf ekranındaki `BookshelfView`'in
/// kendisidir (gömülü, küçültülmüş): yakınlaşınca aynı sürükleme, sıralama,
/// yatırma ve yığma kuralları odadaki rafta çalışır.
class RoomView extends ConsumerStatefulWidget {
  const RoomView({super.key, required this.books, this.now, this.weather});

  final List<Book> books;

  /// Testte sabit saat.
  final DateTime Function()? now;

  /// Verilirse hava bu olur (test, deneme); yoksa konumdan ya da rastgele.
  final WeatherKind? weather;

  @override
  ConsumerState<RoomView> createState() => _RoomViewState();
}

class _RoomViewState extends ConsumerState<RoomView>
    with TickerProviderStateMixin {
  final _clock = ValueNotifier(const RoomClock());

  /// Pencere dışındaki hareketin saati (saniye); gemiler, kuşlar, yağmur.
  final _outsideClock = ValueNotifier<double>(0);
  Ticker? _outsideTicker;

  /// Konumdan gelen hava ve konum; yoksa rastgele hava, varsayılan konum.
  RoomWeather _live = const RoomWeather();
  Timer? _weatherTimer;
  final _zoom = TransformationController();
  late final AnimationController _zoomAnim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 550),
  );
  Animation<Matrix4>? _zoomTween;
  Timer? _tick;
  Ticker? _player;
  Duration _lastPlay = Duration.zero;
  Size? _viewport;
  Proj? _proj;
  bool _zoomed = false;

  /// Yeri seçilen eşya (yer işaretleri görünür).
  DecorItem? _placing;

  DateTime _now() => widget.now?.call() ?? DateTime.now();

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) ref.read(roomShelfOpenProvider.notifier).set(false);
    });
    // Gerçek saatte ışık dakikada bir yenilenir.
    _tick = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted && _clock.value.minutes == null) setState(() {});
    });
    _clock.addListener(_clockChanged);
    if (roomOutsideAnimated && widget.weather == null) {
      _refreshWeather();
      _weatherTimer = Timer.periodic(
        const Duration(minutes: 30),
        (_) => _refreshWeather(),
      );
    }
    if (roomOutsideAnimated) {
      _outsideTicker = createTicker(
        (e) => _outsideClock.value = e.inMicroseconds / 1e6,
      )..start();
    }
    _zoomAnim.addListener(() {
      final t = _zoomTween;
      if (t != null) _zoom.value = t.value;
    });
    _zoom.addListener(() {
      final z = _zoom.value.getMaxScaleOnAxis() > 1.25;
      if (z != _zoomed) {
        setState(() => _zoomed = z);
        ref.read(roomShelfOpenProvider.notifier).set(z);
      }
    });
  }

  Future<void> _refreshWeather() async {
    final w = await fetchRoomWeather();
    if (mounted) setState(() => _live = w);
  }

  void _clockChanged() {
    final playing = _clock.value.playing;
    if (playing && _player == null) {
      _lastPlay = Duration.zero;
      _player = createTicker((elapsed) {
        final dt = (elapsed - _lastPlay).inMicroseconds / 1e6;
        _lastPlay = elapsed;
        final c = _clock.value;
        final start = c.minutes ?? _minutesOf(_now());
        // Bir gün 24 saniye: saniyede bir saat.
        _clock.value = c.copyWith(minutes: () => (start + dt * 60) % 1440);
      })..start();
    } else if (!playing && _player != null) {
      _player!.dispose();
      _player = null;
    }
    setState(() {});
  }

  @override
  void dispose() {
    _tick?.cancel();
    _weatherTimer?.cancel();
    _outsideTicker?.dispose();
    _outsideClock.dispose();
    _player?.dispose();
    _zoomAnim.dispose();
    _zoom.dispose();
    _clock.dispose();
    super.dispose();
  }

  Future<void> _animateTo(Matrix4 target) {
    _zoomTween = Matrix4Tween(
      begin: _zoom.value,
      end: target,
    ).animate(CurvedAnimation(parent: _zoomAnim, curve: Curves.easeInOutCubic));
    return _zoomAnim.forward(from: 0).orCancel.catchError((_) {});
  }

  /// Kalınlık kabuğunu belirginleştiren abartı: kamera uzak olduğu için
  /// gerçek perspektif ancak birkaç piksel verir.
  static const _depthBoost = 3.0;

  /// Rafta dik duran kitabın kalınlık kabuğu: kitap derinliği ekranda ne kadar
  /// kayar (kitaplığın içi için ortalanmış kameradan; üstten sayfalar, yandan
  /// kapak). [x], [w], [h]: raf pikseli.
  ShelfDepth? _depthFor(
    Proj proj,
    int shelf,
    double x,
    double w,
    double h, {
    double? depthPx,
  }) {
    final g = _geom;
    if (g == null || shelf >= g.rows.length) return null;
    final cp = proj.recenteredX(Room.caseCenter, Room.bookZ);
    final k = _shelfMeters * proj.scale(Room.bookZ);
    // Raf pikseli ekranda soldan sağa; dünya x'i ters (sahne çevrik).
    final xl = g.x1 - Room.caseBoard - x * _shelfMeters,
        xr = xl - w * _shelfMeters;
    final yb = g.rows[shelf].bottom, yt = yb + h * _shelfMeters;
    // Bir kitabın derinliği boyunun yaklaşık yüzde 60'ı; raf derinliğini aşmaz.
    final depth = ((depthPx ?? 0.6 * h) * _shelfMeters).clamp(
      0.05,
      Room.bookZ - 0.04,
    );
    const zf = 0.0;
    Offset d(double px, double py) =>
        (cp.p(px, py, Room.bookZ - depth) - cp.p(px, py, Room.bookZ + zf)) *
        (_depthBoost / k);
    return ShelfDepth(d(xl, yt), d(xr, yt), d(xl, yb), d(xr, yb));
  }

  /// Son çizilen kitaplığın ölçüsü (rafın boş yerine dokununca yakınlaşmak için).
  CaseGeom? _geom;

  /// Kitaplığa yakınlaşır (düzenlemek için).
  Future<void> _zoomToCase(CaseGeom geom) async {
    final vp = _viewport, proj = _proj;
    if (vp == null || proj == null || _placing != null) return;
    final r = proj.rect(geom.x0, geom.legs, geom.x1, geom.top, Room.caseDepth);
    final s = math.min(
      vp.width / (r.width * 1.06),
      vp.height / (r.height * 1.08),
    );
    final tx = vp.width / 2 - r.center.dx * s;
    final ty = vp.height / 2 - r.center.dy * s;
    await _animateTo(
      Matrix4.identity()
        ..translateByDouble(tx, ty, 0, 1)
        ..scaleByDouble(s, s, 1, 1),
    );
  }

  Matrix4 _home(Proj proj, Size vp) {
    // Başta kitaplık ile pencere birlikte görünsün.
    // Kitaplık ekranın sağ yarısında, pencere solda görünsün.
    final center = proj.p(Room.caseCenter + 0.75, 1, 0).dx;
    final tx = (vp.width / 2 - center).clamp(vp.width - proj.width, 0.0);
    final ty = (vp.height - proj.height) / 2;
    return Matrix4.identity()..translateByDouble(tx, math.min(0, ty), 0, 1);
  }

  Future<void> _openMarket() async {
    final item = await showRoomMarket(context);
    if (item == null || !mounted) return;
    setState(() => _placing = item);
    final vp = _viewport, proj = _proj;
    if (vp != null && proj != null) _animateTo(_home(proj, vp));
  }

  /// Rafa konan süsler kitap gibi raf öğesidir (negatif kimlikli sahte kitap);
  /// yerleri odanın kaydındadır.
  List<Book> _decorBooks(RoomState room) => [
    for (final e in room.placed.entries)
      if (e.value == shelfSpot && e.key.onShelf)
        Book(
          id: e.key.shelfId,
          title: e.key.name,
          author: '',
          language: 'tr',
          scanStatus: ScanStatus.none,
          createdAt: DateTime(2000),
          shelf: room.shelfPos[e.key]?.shelf,
          shelfOrder: room.shelfPos[e.key]?.order,
          shelfX: room.shelfPos[e.key]?.x,
        ),
  ];

  ShelfDecorSpec _decorSpec(DecorItem item, ShelfStyle wood) {
    final (w, h) = item.shelfSize;
    final (pw, ph) = (w / _shelfMeters, h / _shelfMeters);
    return ShelfDecorSpec(
      width: pw,
      height: ph,
      builder: (elevation) => ShelfDecorSprite(
        item: item,
        wood: wood,
        width: pw,
        height: ph,
        elevation: elevation,
      ),
    );
  }

  /// Düzen kaydedilince süslerin yeri odanın kaydına yazılır.
  void _decorSaved(ShelfLayout layout, Map<int, double> positions) {
    final room = RoomState.decode(
      ref.read(settingsProvider).room,
      legacySpot: legacySpot,
    );
    final pos = <DecorItem, ShelfPos>{};
    for (var s = 0; s < layout.length; s++) {
      for (var i = 0; i < layout[s].length; i++) {
        final item = DecorItem.ofShelfId(layout[s][i]);
        if (item == null || room.placed[item] != shelfSpot) continue;
        pos[item] = (shelf: s, order: i, x: positions[item.shelfId] ?? 0);
      }
    }
    if (pos.isEmpty) return;
    ref
        .read(settingsProvider.notifier)
        .setRoom(room.withShelfPos(pos).encode());
  }

  void _place(DecorItem item, Spot spot) {
    final settings = ref.read(settingsProvider);
    final room = RoomState.decode(settings.room, legacySpot: legacySpot);
    ref
        .read(settingsProvider.notifier)
        .setRoom(room.place(item, spot.id).encode());
    setState(() => _placing = null);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(settingsProvider);
    final room = RoomState.decode(settings.room, legacySpot: legacySpot);
    final stats = ref.watch(badgeStatsProvider);
    final coins = stats == null ? null : room.balance(earnedCoins(stats));
    final clock = _clock.value;
    final time = clock.at(_now());
    final light = RoomLight.at(
      sunAt(
        time,
        latitude: _live.latitude ?? defaultLatitude,
        longitude: _live.longitude,
      ),
      lamps: clock.lamps,
      brightness: room.brightness,
      weather: widget.weather ?? _live.kind ?? WeatherKind.random(_now()),
    );
    final wood = finishStyle(room.finish);
    final bottom = MediaQuery.paddingOf(context).bottom;
    return LayoutBuilder(
      builder: (context, box) {
        final vp = Size(box.maxWidth, box.maxHeight - bottom);
        final proj = Proj(vp.height);
        _proj = proj;
        if (_viewport != vp) {
          final first = _viewport == null;
          _viewport = vp;
          if (first || !_zoomed) _zoom.value = _home(proj, vp);
        }
        final decor = _decorBooks(room);
        final shelfBooks = [...widget.books, ...decor];
        final plan = _ShelfPlan.of(
          ref,
          shelfBooks,
          settings.shelfCount,
          room.model,
          decor: {
            for (final i in room.placed.entries)
              if (i.value == shelfSpot && i.key.onShelf)
                i.key.shelfId: _decorSpec(i.key, wood),
          },
          onSaved: _decorSaved,
          depthOf: (shelf, x, w, h, {depthPx}) =>
              _depthFor(proj, shelf, x, w, h, depthPx: depthPx),
          onEmptyTap: () {
            final g = _geom;
            if (g != null) _zoomToCase(g);
          },
        );
        _geom = plan.geom;
        final look = RoomLook(
          light: light,
          layout: RoomLayout(room, plan.geom, plan.booksWidth),
          wood: wood,
          time: time,
        );
        return Padding(
          padding: EdgeInsets.only(bottom: bottom),
          child: Stack(
            children: [
              Positioned.fill(
                child: ColoredBox(
                  color: light.shade(const Color(0xFF8E7F6E)),
                  child: InteractiveViewer(
                    key: const ValueKey('room'),
                    transformationController: _zoom,
                    constrained: false,
                    minScale: 1,
                    maxScale: 8,
                    child: _scene(proj, look, plan, shelfBooks),
                  ),
                ),
              ),
              if (_placing == null) ...[
                Positioned(
                  top: 8,
                  left: 8,
                  child: _TimeChip(
                    time: time,
                    light: light,
                    simulated: clock.minutes != null,
                    onTap: () => showRoomTime(context, _clock, _now),
                  ),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: _Chip(
                    key: const ValueKey('room_market'),
                    icon: Icons.storefront_outlined,
                    label: coins == null ? '' : l10n.roomCoins(coins),
                    onTap: _openMarket,
                  ),
                ),
                if (_zoomed)
                  Positioned(
                    bottom: 12,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: _Chip(
                        key: const ValueKey('room_zoom_out'),
                        icon: Icons.zoom_out_map,
                        label: l10n.roomBackToRoom,
                        onTap: () => _animateTo(_home(proj, vp)),
                      ),
                    ),
                  ),
              ] else
                Positioned(
                  top: 8,
                  left: 8,
                  right: 8,
                  child: Center(
                    child: _Chip(
                      key: const ValueKey('room_pick_cancel'),
                      icon: Icons.close,
                      label: l10n.roomPick(decorName(l10n, _placing!)),
                      onTap: () => setState(() => _placing = null),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _scene(
    Proj proj,
    RoomLook look,
    _ShelfPlan plan,
    List<Book> shelfBooks,
  ) {
    final geom = plan.geom;
    final caseRect = proj.rect(
      geom.x0,
      math.max(0.0, geom.legs - 0.12),
      geom.x1,
      geom.top,
      Room.caseDepth,
    );
    final placing = _placing;
    // Raf pikselinin ekrandaki ölçeği: kitapların durduğu düzlemde.
    final k = _shelfMeters * proj.scale(Room.bookZ);
    // Sahne yatay çevrik: kitaplığın ekrandaki sol kenarı x1'dir.
    final top = proj.p(geom.x1, plan.topMeters(geom), Room.bookZ);
    return SizedBox(
      width: proj.width,
      height: proj.height,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: RoomOutsidePainter(
                proj: proj,
                light: look.light,
                clock: _outsideClock,
              ),
            ),
          ),
          Positioned.fill(
            child: CustomPaint(painter: RoomBackPainter(proj, look)),
          ),
          Positioned(
            left: top.dx,
            top: top.dy,
            width: plan.spec.width,
            height: plan.spec.shelfHeight * geom.rows.length,
            child: Transform.scale(
              scale: k,
              alignment: Alignment.topLeft,
              child: ColorFiltered(
                colorFilter: ColorFilter.matrix(
                  look.light.matrix(lamp: look.caseLamp),
                ),
                child: BookshelfView(books: shelfBooks, embedded: plan.spec),
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: RoomFrontPainter(proj, look)),
            ),
          ),
          // Uzaktayken dokunmak kitaplığa yakınlaştırır; yakınken kitaplık
          // doğrudan düzenlenir.
          if (!_zoomed)
            Positioned.fromRect(
              rect: caseRect,
              child: GestureDetector(
                key: const ValueKey('room_bookcase'),
                behavior: HitTestBehavior.opaque,
                onTap: () => _zoomToCase(geom),
              ),
            ),
          if (placing != null)
            for (final spot in look.layout.choicesFor(placing))
              _marker(proj, spot, look.layout.state.at(spot.id) == placing, () {
                _place(placing, spot);
              }),
        ],
      ),
    );
  }

  Widget _marker(Proj proj, Spot spot, bool current, VoidCallback onTap) {
    final lift = switch (spot.kind) {
      DecorKind.floor => 0.5,
      DecorKind.seat => 0.45,
      DecorKind.small => 0.08,
      DecorKind.desk => 0.5,
      _ => 0.0,
    };
    final o = proj.p(spot.x, spot.y + lift, spot.z);
    const size = 40.0;
    return Positioned(
      left: o.dx - size / 2,
      top: o.dy - size / 2,
      width: size,
      height: size,
      child: GestureDetector(
        key: ValueKey('room_spot_${spot.id}'),
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: (current ? const Color(0xFF3E8E41) : Colors.white)
                .withValues(alpha: 0.85),
            border: Border.all(color: const Color(0xFF2B2622), width: 2),
            boxShadow: const [BoxShadow(blurRadius: 6, color: Colors.black38)],
          ),
          child: Icon(
            current ? Icons.check : Icons.add,
            size: 22,
            color: current ? Colors.white : const Color(0xFF2B2622),
          ),
        ),
      ),
    );
  }
}

/// Raf pikselinin odadaki uzunluğu (metre): yan tahta 14 px = 0,035 m.
const _shelfMeters = Room.caseBoard / shelfBoard;

/// Odadaki kitaplığın ölçüleri: raf sayısı raf ekranındaki gibi kitapların
/// sığmasından çıkar (`arrangeShelves`); göz yüksekliği buna göre
/// değişince raf yüksekliği ve kitap boyları da değişir.
class _ShelfPlan {
  _ShelfPlan(this.geom, this.spec);

  factory _ShelfPlan.of(
    WidgetRef ref,
    List<Book> books,
    int shelfCount,
    CaseModel model, {
    Map<int, ShelfDecorSpec> decor = const {},
    void Function(ShelfLayout, Map<int, double>)? onSaved,
    VoidCallback? onEmptyTap,
    ShelfDepthOf? depthOf,
  }) {
    // Kitapların durduğu en modelin iç eninin tamamıdır.
    final base = CaseGeom(1, model: model);
    final capacity = base.innerWidth / _shelfMeters;
    final piles = pilesOf(books);
    final stacked = stackedIds(piles);
    final byId = {for (final b in books) b.id: b};
    var n = model.shelves;
    for (final b in books) {
      if (b.shelf != null && b.shelf! + 1 > n) n = b.shelf! + 1;
    }
    late CaseGeom geom;
    late EmbeddedShelf spec;
    for (var pass = 0; pass < 4; pass++) {
      geom = CaseGeom(n, model: model);
      final rowH = geom.rows.first.top - geom.rows.first.bottom;
      spec = EmbeddedShelf(
        capacity: capacity,
        shelfHeight: (rowH + Room.caseBoard) / _shelfMeters,
        shelves: n,
        decor: decor,
        onSaved: onSaved,
        onEmptyTap: onEmptyTap,
        depthOf: depthOf,
      );
      double height(Book b) =>
          decor[b.id]?.height ?? shelfBookHeight(b, spec.bookMax);
      double width(Book b) =>
          decor[b.id]?.width ?? height(b) * spineAspect(ref, b);
      double slotWidth(Book b) {
        final up = piles[b.id];
        if (up == null) return width(b);
        return [b, for (final id in up) ?byId[id]].map(height).reduce(math.max);
      }

      final count = arrangeShelves(
        [
          for (final b in books)
            if (!stacked.contains(b.id)) b,
        ],
        shelfCount: n,
        capacity: spec.capacity,
        spineWidth: (b) => slotWidth(b) + 3,
      ).length;
      if (count == n) break;
      n = count;
    }
    return _ShelfPlan(geom, spec);
  }

  final CaseGeom geom;
  final EmbeddedShelf spec;

  /// Kitapların durduğu alanın eni (metre).
  double get booksWidth => spec.capacity * _shelfMeters;

  /// Gömülü rafın üst kenarının yüksekliği (metre): ilk rafın kitap tabanı
  /// artı onun üstündeki yükseklik.
  double topMeters(CaseGeom g) =>
      g.rows.first.bottom + (spec.shelfHeight - shelfPlank) * _shelfMeters;
}

int _minutesOf(DateTime t) => t.hour * 60 + t.minute;

class _Chip extends StatelessWidget {
  const _Chip({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.black.withValues(alpha: 0.45),
    shape: const StadiumBorder(),
    child: InkWell(
      customBorder: const StadiumBorder(),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: Colors.white),
            if (label.isNotEmpty) ...[
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

class _TimeChip extends StatelessWidget {
  const _TimeChip({
    required this.time,
    required this.light,
    required this.simulated,
    required this.onTap,
  });

  final DateTime time;
  final RoomLight light;
  final bool simulated;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => _Chip(
    key: const ValueKey('room_time'),
    icon: light.sun.elevation > -4
        ? (light.sun.elevation < 8
              ? Icons.wb_twilight
              : Icons.wb_sunny_outlined)
        : Icons.nightlight_outlined,
    label:
        '${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(time), alwaysUse24HourFormat: true)}'
        '${simulated ? ' ·' : ''}',
    onTap: onTap,
  );
}

/// Saat penceresi: saati kaydır, bir günü oynat, lambaları aç/kapat.
Future<void> showRoomTime(
  BuildContext context,
  ValueNotifier<RoomClock> clock,
  DateTime Function() now,
) => showModalBottomSheet<void>(
  context: context,
  showDragHandle: true,
  builder: (context) {
    final l10n = AppLocalizations.of(context);
    return SafeArea(
      child: ValueListenableBuilder(
        valueListenable: clock,
        builder: (context, c, _) {
          final t = c.at(now());
          final minutes = c.minutes ?? _minutesOf(t).toDouble();
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.roomTime,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.roomTimeHint,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                Row(
                  children: [
                    SizedBox(
                      width: 52,
                      child: Text(
                        MaterialLocalizations.of(context).formatTimeOfDay(
                          TimeOfDay.fromDateTime(t),
                          alwaysUse24HourFormat: true,
                        ),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    Expanded(
                      child: Slider(
                        key: const ValueKey('room_time_slider'),
                        value: minutes.clamp(0, 1439),
                        max: 1439,
                        onChanged: (v) => clock.value = c.copyWith(
                          minutes: () => v,
                          playing: false,
                        ),
                      ),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    FilterChip(
                      key: const ValueKey('room_time_play'),
                      avatar: Icon(c.playing ? Icons.pause : Icons.play_arrow),
                      label: Text(l10n.roomTimePlay),
                      selected: c.playing,
                      onSelected: (v) => clock.value = c.copyWith(playing: v),
                    ),
                    ActionChip(
                      key: const ValueKey('room_time_now'),
                      avatar: const Icon(Icons.schedule),
                      label: Text(l10n.roomTimeNow),
                      onPressed: () => clock.value = c.copyWith(
                        minutes: () => null,
                        playing: false,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  l10n.roomLamps,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 8),
                SegmentedButton<int>(
                  segments: [
                    ButtonSegment(value: 0, label: Text(l10n.roomLampsAuto)),
                    ButtonSegment(value: 1, label: Text(l10n.roomLampsOn)),
                    ButtonSegment(value: 2, label: Text(l10n.roomLampsOff)),
                  ],
                  selected: {c.lamps == null ? 0 : (c.lamps! ? 1 : 2)},
                  onSelectionChanged: (s) => clock.value = c.copyWith(
                    lamps: () => switch (s.first) {
                      1 => true,
                      2 => false,
                      _ => null,
                    },
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  l10n.roomBrightness,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                Consumer(
                  builder: (context, ref, _) {
                    final room = RoomState.decode(
                      ref.watch(settingsProvider.select((s) => s.room)),
                      legacySpot: legacySpot,
                    );
                    return Row(
                      children: [
                        const Icon(Icons.brightness_low, size: 20),
                        Expanded(
                          child: Slider(
                            key: const ValueKey('room_brightness'),
                            value: room.brightness,
                            onChanged: (v) => ref
                                .read(settingsProvider.notifier)
                                .setRoom(room.withBrightness(v).encode()),
                          ),
                        ),
                        const Icon(Icons.brightness_high, size: 20),
                      ],
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  },
);
