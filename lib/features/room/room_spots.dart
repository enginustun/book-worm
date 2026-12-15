import 'room_catalog.dart';
import 'room_scene.dart';

/// Odada eşya konabilecek bir yer. Yerdeki ve duvardaki yerler sabit;
/// kitaplık gözlerindeki yerler raf sayısına ve kitapların kapladığı
/// yere göre değişir.
class Spot {
  const Spot(this.id, this.kind, this.x, this.y, this.z, {this.onDesk = false});

  final String id;
  final DecorKind kind;

  /// Eşyanın oturduğu nokta (metre): yerdekinde zemin, küçük eşyada
  /// üstünde durduğu yüzey, duvardakinde ortası.
  final double x;
  final double y;
  final double z;

  /// Masanın üstünde: masa yoksa kullanılamaz.
  final bool onDesk;
}

/// Avizenin tavandaki yeri.
const chandelierX = -0.25, chandelierZ = 1.0;

/// Odadaki bütün yerler. [booksWidth]: her gözde kitapların kapladığı en
/// (soldan); sağında kalan boşluk süs yeridir.
List<Spot> roomSpots(CaseGeom geom, double booksWidth) {
  final x0 = geom.x0, x1 = geom.x1;
  final (wz0, wz1) = Room.windowZ;
  final (dx0, dx1) = Room.deskX;
  return [
    Spot('desk', DecorKind.desk, (dx0 + dx1) / 2, 0, 0.33),
    const Spot('floorCorner', DecorKind.floor, -0.36, 0, 0.25),
    const Spot('floorWindow', DecorKind.floor, 1.08, 0, 0.36),
    const Spot('floorLeft', DecorKind.floor, -1.5, 0, 1.35),
    const Spot('floorFront', DecorKind.floor, 1.0, 0, 1.95),
    const Spot('seatLeft', DecorKind.seat, -0.95, 0, 1.68),
    const Spot('seatRight', DecorKind.seat, 0.3, 0, 2.1),
    const Spot('rug', DecorKind.rug, -0.2, 0, 1.55),
    const Spot('curtain', DecorKind.window, Room.right, 1.5, 1.4),
    const Spot('wallDesk', DecorKind.wall, -1.15, 1.72, 0.012),
    const Spot('wallCorner', DecorKind.wall, -0.4, 2.0, 0.012),
    if (geom.top < 1.55)
      Spot('wallCase', DecorKind.wall, (x0 + x1) / 2, geom.top + 0.5, 0.012),
    // Duvar rafında en üst tahtanın üstü; camda da tahta gibi.
    if (!geom.model.isFloating) ...[
      Spot('top0', DecorKind.small, x0 + 0.17, geom.top, 0.17),
      Spot('top1', DecorKind.small, (x0 + x1) / 2, geom.top, 0.17),
      Spot('top2', DecorKind.small, x1 - 0.17, geom.top, 0.17),
    ],
    // Kitaplığın içi: süs kitap gibi rafa dizilir, yeri sürüklenerek seçilir.
    Spot(shelfSpot, DecorKind.small, (x0 + x1) / 2, geom.top / 2, 0.2),
    Spot('desk0', DecorKind.small, dx0 + 0.2, Room.deskTop, 0.28, onDesk: true),
    Spot('desk1', DecorKind.small, dx1 - 0.25, Room.deskTop, 0.3, onDesk: true),
    Spot('sill0', DecorKind.small, Room.right - 0.12, 0, wz0 + 0.2),
    Spot('sill1', DecorKind.small, Room.right - 0.12, 0, wz1 - 0.2),
    const Spot('caseLights', DecorKind.shelfLights, 0, 0, 0),
    const Spot('fairy', DecorKind.fairyLights, 0, 0, 0),
    const Spot('ceiling', DecorKind.chandelier, chandelierX, 0, chandelierZ),
  ];
}

/// İlk sürümde her eşyanın tek yeri vardı; eski kayıtlar buraya taşınır.
String? legacySpot(DecorItem i) => switch (i) {
  DecorItem.desk => 'desk',
  DecorItem.deskLamp => 'desk0',
  DecorItem.armchair => 'seatLeft',
  DecorItem.floorLamp => 'floorCorner',
  DecorItem.monstera || DecorItem.ficus => 'floorWindow',
  DecorItem.rugWarm || DecorItem.rugBlue => 'rug',
  DecorItem.curtains || DecorItem.blinds => 'curtain',
  DecorItem.poster || DecorItem.wallClock => 'wallDesk',
  DecorItem.trailingPlant => 'top2',
  DecorItem.globe => 'top1',
  DecorItem.smallPlant => 'top0',
  DecorItem.shell => 'sill0',
  DecorItem.tableClock => 'sill1',
  DecorItem.shelfLights => 'caseLights',
  DecorItem.fairyLights => 'fairy',
  _ => 'ceiling',
};

/// Odanın o anki hâli: hangi eşya hangi yerde, görünüyor mu.
class RoomLayout {
  RoomLayout(this.state, this.geom, this.booksWidth)
    : spots = {for (final s in roomSpots(geom, booksWidth)) s.id: s};

  final RoomState state;
  final CaseGeom geom;
  final double booksWidth;
  final Map<String, Spot> spots;

  bool get hasDesk => spotOf(DecorItem.desk) != null;

  /// Eşyanın odadaki yeri; konmamışsa ya da yeri şu an yoksa (göz doldu,
  /// masa kalktı) null.
  Spot? spotOf(DecorItem i) {
    final id = state.placed[i];
    final s = id == null ? null : spots[id];
    if (s == null || s.kind != i.kind) return null;
    if (s.onDesk && i != DecorItem.desk && !_deskPlaced) return null;
    return s;
  }

  bool get _deskPlaced => spots[state.placed[DecorItem.desk]]?.id == 'desk';

  bool has(DecorItem i) => spotOf(i) != null;

  /// [i] için seçilebilecek yerler.
  List<Spot> choicesFor(DecorItem i) => [
    for (final s in spots.values)
      if (s.kind == i.kind &&
          (!s.onDesk || _deskPlaced) &&
          (s.id != shelfSpot || i.onShelf))
        s,
  ];

  /// Belli bir türdeki görünen eşyalar ve yerleri.
  Iterable<(DecorItem, Spot)> placedOf(DecorKind kind) sync* {
    for (final i in DecorItem.values) {
      if (i.kind != kind) continue;
      final s = spotOf(i);
      if (s != null) yield (i, s);
    }
  }
}
